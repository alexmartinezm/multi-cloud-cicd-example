# Multi-Cloud CI/CD Helm Chart

This Helm chart deploys a multi-cloud CI/CD application with support for Azure AKS and AWS EKS deployments.

## Features

- **Multi-Cloud Support**: Optimized configurations for Azure and AWS
- **Blue/Green Deployments**: Zero-downtime deployment strategy
- **Auto-scaling**: Horizontal Pod Autoscaler with custom metrics
- **Monitoring**: Integrated Prometheus and Grafana
- **Security**: RBAC, Network Policies, and Pod Security Policies
- **High Availability**: Multi-replica deployments with anti-affinity rules

## Prerequisites

- Kubernetes 1.19+
- Helm 3.8+
- PV provisioner support in the underlying infrastructure
- Ingress controller (NGINX for Azure, ALB for AWS)

## Installing the Chart

### Basic Installation

```bash
helm install multicloud-app ./helm/multicloud-app
```

### Azure Deployment

```bash
helm install multicloud-app ./helm/multicloud-app \
  -f ./helm/multicloud-app/values-azure.yaml \
  --set cloudProvider.azure.subscriptionId=your-subscription-id \
  --set cloudProvider.azure.tenantId=your-tenant-id
```

### AWS Deployment

```bash
helm install multicloud-app ./helm/multicloud-app \
  -f ./helm/multicloud-app/values-aws.yaml \
  --set cloudProvider.aws.accountId=your-account-id \
  --set cloudProvider.aws.region=us-west-2
```

### Development Environment

```bash
helm install multicloud-app ./helm/multicloud-app \
  --set app.environment=development \
  --set app.backend.replicaCount=1 \
  --set app.frontend.replicaCount=1 \
  --set postgresql.primary.persistence.size=5Gi
```

## Uninstalling the Chart

```bash
helm uninstall multicloud-app
```

## Configuration

The following table lists the configurable parameters and their default values.

### Global Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `global.imageRegistry` | Global Docker image registry | `""` |
| `global.imagePullSecrets` | Global Docker registry secret names | `[]` |
| `global.storageClass` | Global StorageClass for Persistent Volume(s) | `""` |

### Application Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `app.name` | Application name | `multicloud-app` |
| `app.version` | Application version | `1.0.0` |
| `app.environment` | Application environment | `production` |

### Backend Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `app.backend.enabled` | Enable backend deployment | `true` |
| `app.backend.replicaCount` | Number of backend replicas | `3` |
| `app.backend.image.registry` | Backend image registry | `docker.io` |
| `app.backend.image.repository` | Backend image repository | `multicloud/backend` |
| `app.backend.image.tag` | Backend image tag | `latest` |
| `app.backend.autoscaling.enabled` | Enable HPA for backend | `true` |
| `app.backend.autoscaling.minReplicas` | Minimum number of replicas | `2` |
| `app.backend.autoscaling.maxReplicas` | Maximum number of replicas | `10` |

### Frontend Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `app.frontend.enabled` | Enable frontend deployment | `true` |
| `app.frontend.replicaCount` | Number of frontend replicas | `2` |
| `app.frontend.image.registry` | Frontend image registry | `docker.io` |
| `app.frontend.image.repository` | Frontend image repository | `multicloud/frontend` |
| `app.frontend.image.tag` | Frontend image tag | `latest` |

### Database Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `postgresql.enabled` | Enable PostgreSQL | `true` |
| `postgresql.auth.postgresPassword` | PostgreSQL admin password | `postgres123` |
| `postgresql.auth.database` | PostgreSQL database name | `app_production` |
| `postgresql.primary.persistence.size` | PostgreSQL storage size | `20Gi` |

### Redis Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `redis.enabled` | Enable Redis | `true` |
| `redis.auth.password` | Redis password | `redis123` |
| `redis.master.persistence.size` | Redis storage size | `5Gi` |

### Ingress Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `ingress.enabled` | Enable ingress | `true` |
| `ingress.className` | Ingress class name | `nginx` |
| `ingress.hosts[0].host` | Hostname | `chart-example.local` |
| `ingress.tls` | TLS configuration | `[]` |

### Monitoring Parameters

| Parameter | Description | Default |
|-----------|-------------|---------|
| `monitoring.enabled` | Enable monitoring stack | `true` |
| `monitoring.prometheus.enabled` | Enable Prometheus | `true` |
| `monitoring.grafana.enabled` | Enable Grafana | `true` |
| `monitoring.grafana.adminPassword` | Grafana admin password | `admin123` |

## Cloud-Specific Configurations

### Azure Configuration

```yaml
cloudProvider:
  name: azure
  azure:
    resourceGroup: "your-resource-group"
    subscriptionId: "your-subscription-id"
    tenantId: "your-tenant-id"

loadBalancer:
  azure:
    enabled: true
    annotations:
      service.beta.kubernetes.io/azure-dns-label-name: "multicloud-app"

persistence:
  storageClass: "managed-premium"
```

### AWS Configuration

```yaml
cloudProvider:
  name: aws
  aws:
    region: "us-west-2"
    accountId: "your-account-id"

loadBalancer:
  aws:
    enabled: true
    annotations:
      service.beta.kubernetes.io/aws-load-balancer-type: "nlb"

persistence:
  storageClass: "gp3"
```

## Blue/Green Deployment

To enable blue/green deployments:

```yaml
blueGreen:
  enabled: true
  strategy: blue-green
  autoPromote: false
  scaleDownDelaySeconds: 30
```

## Monitoring and Observability

The chart includes comprehensive monitoring with:

- **Prometheus**: Metrics collection from all components
- **Grafana**: Pre-configured dashboards for application and infrastructure monitoring
- **ServiceMonitor**: Automatic service discovery for Prometheus
- **Alert Rules**: Pre-defined alerting rules for critical metrics

Access Grafana at: `http://monitoring.your-domain.com/grafana`

Default credentials:
- Username: `admin`
- Password: `admin123` (configurable via `monitoring.grafana.adminPassword`)

## Security

The chart implements several security best practices:

- **RBAC**: Role-based access control for service accounts
- **Network Policies**: Restrict network traffic between pods
- **Pod Security Context**: Run containers as non-root user
- **Secret Management**: Secure storage of sensitive configuration

## Troubleshooting

### Common Issues

1. **Pods stuck in Pending state**
   - Check if PersistentVolume provisioner is available
   - Verify resource requests don't exceed node capacity

2. **Ingress not working**
   - Ensure ingress controller is installed
   - Check DNS configuration and certificate setup

3. **Database connection issues**
   - Verify PostgreSQL pod is running
   - Check database credentials in secrets

### Debugging Commands

```bash
# Check pod status
kubectl get pods -l app.kubernetes.io/name=multicloud-app

# Check logs
kubectl logs -l app.kubernetes.io/component=backend

# Describe failing pods
kubectl describe pod <pod-name>

# Check ingress
kubectl get ingress
kubectl describe ingress multicloud-app
```

## Upgrading

To upgrade the chart:

```bash
helm upgrade multicloud-app ./helm/multicloud-app
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test the chart with `helm lint` and `helm template`
5. Submit a pull request

## License

This chart is licensed under the MIT License.
