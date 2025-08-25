import * as cdk from 'aws-cdk-lib';
import * as ec2 from 'aws-cdk-lib/aws-ec2';
import * as eks from 'aws-cdk-lib/aws-eks';
import * as rds from 'aws-cdk-lib/aws-rds';
import * as lambda from 'aws-cdk-lib/aws-lambda';
import * as sqs from 'aws-cdk-lib/aws-sqs';
import * as ssm from 'aws-cdk-lib/aws-ssm';
import * as iam from 'aws-cdk-lib/aws-iam';
import * as ecr from 'aws-cdk-lib/aws-ecr';
import * as logs from 'aws-cdk-lib/aws-logs';
import * as cloudwatch from 'aws-cdk-lib/aws-cloudwatch';
import * as sns from 'aws-cdk-lib/aws-sns';
import * as subscriptions from 'aws-cdk-lib/aws-sns-subscriptions';
import * as events from 'aws-cdk-lib/aws-events';
import * as targets from 'aws-cdk-lib/aws-events-targets';
import * as elasticache from 'aws-cdk-lib/aws-elasticache';
import * as secretsmanager from 'aws-cdk-lib/aws-secretsmanager';
import { Construct } from 'constructs';

export interface MultiCloudCicdStackProps extends cdk.StackProps {
  environment: 'dev' | 'staging' | 'prod';
  projectName?: string;
}

export class MultiCloudCicdStack extends cdk.Stack {
  public readonly vpc: ec2.Vpc;
  public readonly eksCluster: eks.Cluster;
  public readonly database: rds.DatabaseCluster;
  public readonly cache: elasticache.CfnCacheCluster;
  public readonly repository: ecr.Repository;

  constructor(scope: Construct, id: string, props: MultiCloudCicdStackProps) {
    super(scope, id, props);

    const { environment, projectName = 'multicloud-cicd' } = props;
    const namePrefix = `${projectName}-${environment}`;

    // ========================================================================
    // VPC AND NETWORKING
    // ========================================================================

    this.vpc = new ec2.Vpc(this, 'Vpc', {
      vpcName: `${namePrefix}-vpc`,
      maxAzs: 3,
      ipAddresses: ec2.IpAddresses.cidr('10.0.0.0/16'),
      natGateways: environment === 'prod' ? 3 : 1,
      subnetConfiguration: [
        {
          name: 'public',
          subnetType: ec2.SubnetType.PUBLIC,
          cidrMask: 24,
        },
        {
          name: 'private',
          subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS,
          cidrMask: 24,
        },
        {
          name: 'isolated',
          subnetType: ec2.SubnetType.PRIVATE_ISOLATED,
          cidrMask: 24,
        },
      ],
      enableDnsHostnames: true,
      enableDnsSupport: true,
    });

    // VPC Flow Logs for security monitoring
    new ec2.FlowLog(this, 'VpcFlowLog', {
      resourceType: ec2.FlowLogResourceType.fromVpc(this.vpc),
      destination: ec2.FlowLogDestination.toCloudWatchLogs(),
    });

    // ========================================================================
    // SECRETS MANAGEMENT
    // ========================================================================

    const dbSecret = new secretsmanager.Secret(this, 'DatabaseSecret', {
      secretName: `${namePrefix}/database/credentials`,
      description: 'Database credentials for RDS Aurora cluster',
      generateSecretString: {
        secretStringTemplate: JSON.stringify({ username: 'postgres' }),
        generateStringKey: 'password',
        excludeCharacters: '"@/\\',
        passwordLength: 32,
      },
    });

    const jwtSecret = new secretsmanager.Secret(this, 'JwtSecret', {
      secretName: `${namePrefix}/app/jwt-secret`,
      description: 'JWT signing secret for application',
      generateSecretString: {
        excludeCharacters: '"@/\\',
        passwordLength: 64,
      },
    });

    // Store configuration in SSM Parameter Store
    new ssm.StringParameter(this, 'Environment', {
      parameterName: `/${namePrefix}/config/environment`,
      stringValue: environment,
    });

    new ssm.StringParameter(this, 'ProjectName', {
      parameterName: `/${namePrefix}/config/project-name`,
      stringValue: projectName,
    });

    // ========================================================================
    // CONTAINER REGISTRY
    // ========================================================================

    this.repository = new ecr.Repository(this, 'Repository', {
      repositoryName: `${namePrefix}`,
      imageScanOnPush: true,
      imageTagMutability: ecr.TagMutability.MUTABLE,
      lifecycleRules: [
        {
          description: 'Keep only 10 latest images',
          maxImageCount: 10,
          rulePriority: 1,
        },
      ],
    });

    // ========================================================================
    // EKS CLUSTER
    // ========================================================================

    // EKS Service Role
    const eksServiceRole = new iam.Role(this, 'EksServiceRole', {
      assumedBy: new iam.ServicePrincipal('eks.amazonaws.com'),
      managedPolicies: [
        iam.ManagedPolicy.fromAwsManagedPolicyName('AmazonEKSClusterPolicy'),
      ],
    });

    // EKS Node Group Role
    const nodeGroupRole = new iam.Role(this, 'NodeGroupRole', {
      assumedBy: new iam.ServicePrincipal('ec2.amazonaws.com'),
      managedPolicies: [
        iam.ManagedPolicy.fromAwsManagedPolicyName('AmazonEKSWorkerNodePolicy'),
        iam.ManagedPolicy.fromAwsManagedPolicyName('AmazonEKS_CNI_Policy'),
        iam.ManagedPolicy.fromAwsManagedPolicyName('AmazonEC2ContainerRegistryReadOnly'),
        iam.ManagedPolicy.fromAwsManagedPolicyName('AmazonSSMManagedInstanceCore'),
      ],
    });

    // Grant additional permissions for AWS Load Balancer Controller
    nodeGroupRole.addToPolicy(new iam.PolicyStatement({
      effect: iam.Effect.ALLOW,
      actions: [
        'elasticloadbalancing:*',
        'ec2:CreateSecurityGroup',
        'ec2:CreateTags',
        'ec2:DeleteTags',
        'ec2:DescribeInstances',
        'ec2:DescribeInstanceTypes',
        'ec2:DescribeSecurityGroups',
        'ec2:DescribeSubnets',
        'ec2:DescribeVpcs',
        'iam:CreateServiceLinkedRole',
        'iam:GetServerCertificate',
        'iam:ListServerCertificates',
      ],
      resources: ['*'],
    }));

    this.eksCluster = new eks.Cluster(this, 'EksCluster', {
      clusterName: `${namePrefix}-cluster`,
      version: eks.KubernetesVersion.V1_28,
      vpc: this.vpc,
      vpcSubnets: [{ subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS }],
      role: eksServiceRole,
      endpointAccess: eks.EndpointAccess.PUBLIC_AND_PRIVATE,
      defaultCapacity: 0, // We'll add managed node groups separately
      outputClusterName: true,
      outputConfigCommand: true,
      clusterLogging: [
        eks.ClusterLoggingTypes.API,
        eks.ClusterLoggingTypes.AUDIT,
        eks.ClusterLoggingTypes.AUTHENTICATOR,
        eks.ClusterLoggingTypes.CONTROLLER_MANAGER,
        eks.ClusterLoggingTypes.SCHEDULER,
      ],
    });

    // Add managed node groups
    const nodeGroupConfig = {
      instanceTypes: environment === 'prod' 
        ? [new ec2.InstanceType('m5.xlarge')] 
        : [new ec2.InstanceType('m5.large')],
      minSize: environment === 'prod' ? 3 : 1,
      maxSize: environment === 'prod' ? 10 : 5,
      desiredSize: environment === 'prod' ? 3 : 2,
      subnets: { subnetType: ec2.SubnetType.PRIVATE_WITH_EGRESS },
      nodeRole: nodeGroupRole,
      capacityType: eks.CapacityType.ON_DEMAND,
    };

    this.eksCluster.addNodegroupCapacity('PrimaryNodeGroup', nodeGroupConfig);

    // Add spot instances for non-critical workloads
    if (environment !== 'prod') {
      this.eksCluster.addNodegroupCapacity('SpotNodeGroup', {
        ...nodeGroupConfig,
        capacityType: eks.CapacityType.SPOT,
        instanceTypes: [new ec2.InstanceType('m5.large'), new ec2.InstanceType('m4.large')],
        minSize: 0,
        desiredSize: 1,
        taints: [
          {
            key: 'spot-instance',
            value: 'true',
            effect: eks.TaintEffect.NO_SCHEDULE,
          },
        ],
      });
    }

    // Install AWS Load Balancer Controller
    this.eksCluster.addHelmChart('AwsLoadBalancerController', {
      chart: 'aws-load-balancer-controller',
      repository: 'https://aws.github.io/eks-charts',
      namespace: 'kube-system',
      values: {
        clusterName: this.eksCluster.clusterName,
        serviceAccount: {
          create: false,
          name: 'aws-load-balancer-controller',
        },
      },
    });

    // Install Cluster Autoscaler
    this.eksCluster.addHelmChart('ClusterAutoscaler', {
      chart: 'cluster-autoscaler',
      repository: 'https://kubernetes.github.io/autoscaler',
      namespace: 'kube-system',
      values: {
        autoDiscovery: {
          clusterName: this.eksCluster.clusterName,
        },
        awsRegion: this.region,
      },
    });

    // ========================================================================
    // RDS AURORA CLUSTER
    // ========================================================================

    const dbSubnetGroup = new rds.SubnetGroup(this, 'DatabaseSubnetGroup', {
      description: 'Subnet group for Aurora database',
      vpc: this.vpc,
      vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_ISOLATED },
    });

    const dbSecurityGroup = new ec2.SecurityGroup(this, 'DatabaseSecurityGroup', {
      vpc: this.vpc,
      description: 'Security group for Aurora database',
      allowAllOutbound: false,
    });

    dbSecurityGroup.addIngressRule(
      ec2.Peer.ipv4(this.vpc.vpcCidrBlock),
      ec2.Port.tcp(5432),
      'Allow PostgreSQL access from VPC'
    );

    this.database = new rds.DatabaseCluster(this, 'Database', {
      clusterIdentifier: `${namePrefix}-aurora-cluster`,
      engine: rds.DatabaseClusterEngine.auroraPostgres({
        version: rds.AuroraPostgresEngineVersion.VER_15_4,
      }),
      credentials: rds.Credentials.fromSecret(dbSecret),
      instanceProps: {
        instanceType: environment === 'prod' 
          ? ec2.InstanceType.of(ec2.InstanceClass.R6G, ec2.InstanceSize.LARGE)
          : ec2.InstanceType.of(ec2.InstanceClass.R6G, ec2.InstanceSize.MEDIUM),
        vpc: this.vpc,
        vpcSubnets: { subnetType: ec2.SubnetType.PRIVATE_ISOLATED },
        securityGroups: [dbSecurityGroup],
      },
      instances: environment === 'prod' ? 2 : 1,
      backup: {
        retention: cdk.Duration.days(environment === 'prod' ? 30 : 7),
        preferredWindow: '03:00-04:00',
      },
      preferredMaintenanceWindow: 'Sun:04:00-Sun:05:00',
      deletionProtection: environment === 'prod',
      storageEncrypted: true,
      monitoring: {
        interval: cdk.Duration.seconds(60),
      },
    });

    // ========================================================================
    // ELASTICACHE REDIS
    // ========================================================================

    const cacheSubnetGroup = new elasticache.CfnSubnetGroup(this, 'CacheSubnetGroup', {
      description: 'Subnet group for Redis cache',
      subnetIds: this.vpc.isolatedSubnets.map(subnet => subnet.subnetId),
    });

    const cacheSecurityGroup = new ec2.SecurityGroup(this, 'CacheSecurityGroup', {
      vpc: this.vpc,
      description: 'Security group for Redis cache',
      allowAllOutbound: false,
    });

    cacheSecurityGroup.addIngressRule(
      ec2.Peer.ipv4(this.vpc.vpcCidrBlock),
      ec2.Port.tcp(6379),
      'Allow Redis access from VPC'
    );

    this.cache = new elasticache.CfnCacheCluster(this, 'Cache', {
      cacheNodeType: environment === 'prod' ? 'cache.r6g.large' : 'cache.r6g.medium',
      engine: 'redis',
      engineVersion: '7.0',
      numCacheNodes: 1,
      vpcSecurityGroupIds: [cacheSecurityGroup.securityGroupId],
      cacheSubnetGroupName: cacheSubnetGroup.ref,
      transitEncryptionEnabled: true,
      atRestEncryptionEnabled: true,
    });

    // ========================================================================
    // SQS QUEUES
    // ========================================================================

    const deadLetterQueue = new sqs.Queue(this, 'DeadLetterQueue', {
      queueName: `${namePrefix}-dlq`,
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      retentionPeriod: cdk.Duration.days(14),
    });

    const mainQueue = new sqs.Queue(this, 'MainQueue', {
      queueName: `${namePrefix}-main-queue`,
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      visibilityTimeout: cdk.Duration.seconds(300),
      deadLetterQueue: {
        queue: deadLetterQueue,
        maxReceiveCount: 3,
      },
    });

    const notificationQueue = new sqs.Queue(this, 'NotificationQueue', {
      queueName: `${namePrefix}-notifications`,
      encryption: sqs.QueueEncryption.KMS_MANAGED,
      visibilityTimeout: cdk.Duration.seconds(60),
    });

    // ========================================================================
    // LAMBDA FUNCTIONS
    // ========================================================================

    // Event processor Lambda
    const eventProcessorFunction = new lambda.Function(this, 'EventProcessor', {
      functionName: `${namePrefix}-event-processor`,
      runtime: lambda.Runtime.NODEJS_18_X,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          console.log('Processing event:', JSON.stringify(event, null, 2));
          
          // Process SQS messages
          for (const record of event.Records) {
            const message = JSON.parse(record.body);
            console.log('Processing message:', message);
            
            // Add your business logic here
            // This could trigger deployments, send notifications, etc.
          }
          
          return { statusCode: 200, body: 'Events processed successfully' };
        };
      `),
      environment: {
        ENVIRONMENT: environment,
        PROJECT_NAME: projectName,
        DATABASE_SECRET_ARN: dbSecret.secretArn,
      },
      timeout: cdk.Duration.minutes(5),
      memorySize: 512,
      logRetention: logs.RetentionDays.ONE_MONTH,
    });

    // Grant permissions to access secrets and SQS
    dbSecret.grantRead(eventProcessorFunction);
    mainQueue.grantConsumeMessages(eventProcessorFunction);

    // Configure SQS as trigger
    eventProcessorFunction.addEventSource(
      new lambda.eventSources.SqsEventSource(mainQueue, {
        batchSize: 10,
        maxBatchingWindow: cdk.Duration.seconds(5),
      })
    );

    // Notification processor Lambda
    const notificationFunction = new lambda.Function(this, 'NotificationProcessor', {
      functionName: `${namePrefix}-notification-processor`,
      runtime: lambda.Runtime.NODEJS_18_X,
      handler: 'index.handler',
      code: lambda.Code.fromInline(`
        exports.handler = async (event) => {
          console.log('Processing notifications:', JSON.stringify(event, null, 2));
          
          for (const record of event.Records) {
            const message = JSON.parse(record.body);
            console.log('Sending notification:', message);
            
            // Add notification logic here (email, Slack, etc.)
          }
          
          return { statusCode: 200, body: 'Notifications sent successfully' };
        };
      `),
      environment: {
        ENVIRONMENT: environment,
        PROJECT_NAME: projectName,
      },
      timeout: cdk.Duration.minutes(2),
      memorySize: 256,
      logRetention: logs.RetentionDays.ONE_MONTH,
    });

    notificationQueue.grantConsumeMessages(notificationFunction);
    notificationFunction.addEventSource(
      new lambda.eventSources.SqsEventSource(notificationQueue, {
        batchSize: 5,
      })
    );

    // ========================================================================
    // SNS TOPICS AND SUBSCRIPTIONS
    // ========================================================================

    const alertTopic = new sns.Topic(this, 'AlertTopic', {
      topicName: `${namePrefix}-alerts`,
      displayName: 'Multi-Cloud CI/CD Alerts',
    });

    // Add email subscription (replace with actual email)
    alertTopic.addSubscription(
      new subscriptions.EmailSubscription('ops@company.com')
    );

    // Add SQS subscription for processing
    alertTopic.addSubscription(
      new subscriptions.SqsSubscription(notificationQueue)
    );

    // ========================================================================
    // CLOUDWATCH MONITORING AND ALARMS
    // ========================================================================

    // EKS Cluster monitoring
    new cloudwatch.Alarm(this, 'EksClusterHighCpuAlarm', {
      alarmName: `${namePrefix}-eks-high-cpu`,
      alarmDescription: 'EKS cluster CPU usage is high',
      metric: new cloudwatch.Metric({
        namespace: 'AWS/EKS',
        metricName: 'cluster_cpu_utilization',
        dimensionsMap: {
          ClusterName: this.eksCluster.clusterName,
        },
        statistic: 'Average',
        period: cdk.Duration.minutes(5),
      }),
      threshold: 80,
      evaluationPeriods: 2,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
    });

    // RDS monitoring
    new cloudwatch.Alarm(this, 'RdsHighConnectionsAlarm', {
      alarmName: `${namePrefix}-rds-high-connections`,
      alarmDescription: 'RDS connection count is high',
      metric: this.database.metricDatabaseConnections({
        statistic: 'Average',
        period: cdk.Duration.minutes(5),
      }),
      threshold: 80,
      evaluationPeriods: 2,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
    });

    // Lambda error monitoring
    new cloudwatch.Alarm(this, 'LambdaErrorAlarm', {
      alarmName: `${namePrefix}-lambda-errors`,
      alarmDescription: 'Lambda function errors detected',
      metric: eventProcessorFunction.metricErrors({
        statistic: 'Sum',
        period: cdk.Duration.minutes(5),
      }),
      threshold: 1,
      evaluationPeriods: 1,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_OR_EQUAL_TO_THRESHOLD,
    });

    // SQS queue monitoring
    new cloudwatch.Alarm(this, 'SqsQueueDepthAlarm', {
      alarmName: `${namePrefix}-sqs-queue-depth`,
      alarmDescription: 'SQS queue has too many messages',
      metric: mainQueue.metricApproximateNumberOfVisibleMessages({
        statistic: 'Average',
        period: cdk.Duration.minutes(5),
      }),
      threshold: 100,
      evaluationPeriods: 2,
      comparisonOperator: cloudwatch.ComparisonOperator.GREATER_THAN_THRESHOLD,
    });

    // ========================================================================
    // EVENTBRIDGE RULES
    // ========================================================================

    // Rule for EKS events
    new events.Rule(this, 'EksEventRule', {
      ruleName: `${namePrefix}-eks-events`,
      description: 'Capture EKS cluster events',
      eventPattern: {
        source: ['aws.eks'],
        detailType: ['EKS Cluster State Change'],
        detail: {
          clusterName: [this.eksCluster.clusterName],
        },
      },
      targets: [
        new targets.SqsQueue(notificationQueue),
        new targets.SnsTopic(alertTopic),
      ],
    });

    // Rule for RDS events
    new events.Rule(this, 'RdsEventRule', {
      ruleName: `${namePrefix}-rds-events`,
      description: 'Capture RDS cluster events',
      eventPattern: {
        source: ['aws.rds'],
        detailType: ['RDS DB Cluster Event'],
      },
      targets: [
        new targets.SqsQueue(notificationQueue),
      ],
    });

    // ========================================================================
    // OUTPUTS
    // ========================================================================

    new cdk.CfnOutput(this, 'VpcId', {
      value: this.vpc.vpcId,
      description: 'VPC ID',
      exportName: `${namePrefix}-vpc-id`,
    });

    new cdk.CfnOutput(this, 'EksClusterName', {
      value: this.eksCluster.clusterName,
      description: 'EKS cluster name',
      exportName: `${namePrefix}-eks-cluster-name`,
    });

    new cdk.CfnOutput(this, 'EksClusterArn', {
      value: this.eksCluster.clusterArn,
      description: 'EKS cluster ARN',
      exportName: `${namePrefix}-eks-cluster-arn`,
    });

    new cdk.CfnOutput(this, 'DatabaseClusterEndpoint', {
      value: this.database.clusterEndpoint.hostname,
      description: 'RDS Aurora cluster endpoint',
      exportName: `${namePrefix}-db-endpoint`,
    });

    new cdk.CfnOutput(this, 'DatabaseSecretArn', {
      value: dbSecret.secretArn,
      description: 'Database credentials secret ARN',
      exportName: `${namePrefix}-db-secret-arn`,
    });

    new cdk.CfnOutput(this, 'ContainerRepositoryUri', {
      value: this.repository.repositoryUri,
      description: 'ECR repository URI',
      exportName: `${namePrefix}-ecr-uri`,
    });

    new cdk.CfnOutput(this, 'MainQueueUrl', {
      value: mainQueue.queueUrl,
      description: 'Main SQS queue URL',
      exportName: `${namePrefix}-main-queue-url`,
    });

    new cdk.CfnOutput(this, 'NotificationQueueUrl', {
      value: notificationQueue.queueUrl,
      description: 'Notification SQS queue URL',
      exportName: `${namePrefix}-notification-queue-url`,
    });

    new cdk.CfnOutput(this, 'AlertTopicArn', {
      value: alertTopic.topicArn,
      description: 'SNS alert topic ARN',
      exportName: `${namePrefix}-alert-topic-arn`,
    });

    new cdk.CfnOutput(this, 'CacheClusterEndpoint', {
      value: this.cache.attrRedisEndpointAddress,
      description: 'Redis cache cluster endpoint',
      exportName: `${namePrefix}-cache-endpoint`,
    });

    new cdk.CfnOutput(this, 'Environment', {
      value: environment,
      description: 'Environment name',
      exportName: `${namePrefix}-environment`,
    });

    // ========================================================================
    // TAGS
    // ========================================================================

    cdk.Tags.of(this).add('Project', projectName);
    cdk.Tags.of(this).add('Environment', environment);
    cdk.Tags.of(this).add('ManagedBy', 'AWS-CDK');
    cdk.Tags.of(this).add('CostCenter', 'Engineering');
    cdk.Tags.of(this).add('Owner', 'DevOps-Team');
  }
}
