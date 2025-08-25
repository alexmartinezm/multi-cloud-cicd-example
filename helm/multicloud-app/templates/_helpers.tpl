{{/*
Expand the name of the chart.
*/}}
{{- define "multicloud-app.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "multicloud-app.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "multicloud-app.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "multicloud-app.labels" -}}
helm.sh/chart: {{ include "multicloud-app.chart" . }}
{{ include "multicloud-app.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: {{ include "multicloud-app.name" . }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "multicloud-app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "multicloud-app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "multicloud-app.serviceAccountName" -}}
{{- if .Values.security.serviceAccount.create }}
{{- default (include "multicloud-app.fullname" .) .Values.security.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.security.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Generate the database connection string
*/}}
{{- define "multicloud-app.databaseUrl" -}}
{{- if .Values.postgresql.enabled }}
{{- printf "postgresql://postgres:%s@%s-postgresql:5432/%s" .Values.global.postgresql.auth.postgresPassword (include "multicloud-app.fullname" .) .Values.global.postgresql.auth.database }}
{{- else }}
{{- .Values.externalDatabase.url }}
{{- end }}
{{- end }}

{{/*
Generate the Redis connection string
*/}}
{{- define "multicloud-app.redisUrl" -}}
{{- if .Values.redis.enabled }}
{{- printf "%s-redis-master:6379,password=%s" (include "multicloud-app.fullname" .) .Values.global.redis.auth.password }}
{{- else }}
{{- .Values.externalRedis.url }}
{{- end }}
{{- end }}

{{/*
Get the cloud provider specific annotations
*/}}
{{- define "multicloud-app.cloudAnnotations" -}}
{{- if eq .Values.cloudProvider.name "azure" }}
kubernetes.azure.com/managed: "true"
{{- else if eq .Values.cloudProvider.name "aws" }}
eks.amazonaws.com/component: "pod"
{{- else if eq .Values.cloudProvider.name "gcp" }}
gcp.kubernetes.io/managed: "true"
{{- end }}
{{- end }}

{{/*
Generate environment-specific configuration
*/}}
{{- define "multicloud-app.environmentConfig" -}}
{{- $env := .Values.app.environment }}
{{- if hasKey .Values.environments $env }}
{{- $envConfig := index .Values.environments $env }}
{{- toYaml $envConfig }}
{{- end }}
{{- end }}

{{/*
Blue/Green deployment selector
*/}}
{{- define "multicloud-app.blueGreenSelector" -}}
{{- if .Values.blueGreen.enabled }}
version: {{ .Values.blueGreen.activeVersion | default "blue" }}
{{- end }}
{{- end }}

{{/*
Get the appropriate ingress class name based on cloud provider
*/}}
{{- define "multicloud-app.ingressClassName" -}}
{{- if eq .Values.cloudProvider.name "azure" }}
{{- "nginx" }}
{{- else if eq .Values.cloudProvider.name "aws" }}
{{- "alb" }}
{{- else if eq .Values.cloudProvider.name "gcp" }}
{{- "gce" }}
{{- else }}
{{- .Values.ingress.className }}
{{- end }}
{{- end }}

{{/*
Storage class based on cloud provider
*/}}
{{- define "multicloud-app.storageClass" -}}
{{- if .Values.global.storageClass }}
{{- .Values.global.storageClass }}
{{- else if eq .Values.cloudProvider.name "azure" }}
{{- "managed-premium" }}
{{- else if eq .Values.cloudProvider.name "aws" }}
{{- "gp3" }}
{{- else if eq .Values.cloudProvider.name "gcp" }}
{{- "standard-rwo" }}
{{- else }}
{{- .Values.persistence.storageClass }}
{{- end }}
{{- end }}

{{/*
Cloud provider specific resource annotations
*/}}
{{- define "multicloud-app.cloudResourceAnnotations" -}}
{{- if eq .Values.cloudProvider.name "azure" }}
{{- if .Values.cloudProvider.azure.resourceGroup }}
azure.workload.identity/resource-group: {{ .Values.cloudProvider.azure.resourceGroup }}
{{- end }}
{{- if .Values.cloudProvider.azure.subscriptionId }}
azure.workload.identity/subscription-id: {{ .Values.cloudProvider.azure.subscriptionId }}
{{- end }}
{{- else if eq .Values.cloudProvider.name "aws" }}
{{- if .Values.cloudProvider.aws.region }}
eks.amazonaws.com/region: {{ .Values.cloudProvider.aws.region }}
{{- end }}
{{- if .Values.cloudProvider.aws.accountId }}
eks.amazonaws.com/account-id: {{ .Values.cloudProvider.aws.accountId }}
{{- end }}
{{- end }}
{{- end }}
