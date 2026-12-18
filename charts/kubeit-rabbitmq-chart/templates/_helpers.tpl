{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "kubeit-rabbit-chart.fullname" -}}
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
{{- define "kubeit-rabbit-chart.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "kubeit-rabbit-chart.labels" -}}
helm.sh/chart: {{ include "kubeit-rabbit-chart.chart" . }}
{{ include "kubeit-rabbit-chart.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "kubeit-rabbit-chart.selectorLabels" -}}
app.kubernetes.io/name: {{ include "kubeit-rabbit-chart.clusterName" . | quote }}
app.kubernetes.io/component: {{ default .Release.Name .Values.component }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "kubeit-rabbit-chart.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "kubeit-rabbit-chart.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}


{{- define "kubeit-rabbit-chart.tenantName" -}}
{{- default .Values.tenantName (default dict .Values.kubeit).tenantName -}}
{{- end -}}

{{- define "kubeit-rabbit-chart.clusterColour" -}}
{{- default .Values.clusterColour (default dict .Values.kubeit).clusterColour -}}
{{- end -}}

{{- define "kubeit-rabbit-chart.clusterName" -}}
{{- printf "%s-%s" .Release.Name (include "kubeit-rabbit-chart.tenantName" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Virtual Service Host
*/}}

{{- define "internaldns.host" -}}
{{- $platform := default dict .Values.kubeit -}}
{{- printf "rabbitmq-%s-%s.%s.%s.%s.%s" (include "kubeit-rabbit-chart.tenantName" .) .Release.Name (include "kubeit-rabbit-chart.clusterColour" .) (default .Values.shortRegion $platform.shortRegion) (default .Values.env $platform.env) (default .Values.internalDnsDomain $platform.internalDnsDomain) -}}
{{- end -}}

{{/*
StorageClass name

Used only to bind the static PersistentVolume to its PVC (no StorageClass object is created).
Must be unique across releases in the cluster when perRelease is enabled.
Allow overriding via storageClass.name.
*/}}
{{- define "kubeit-rabbit-chart.storageClassName" -}}
{{- if .Values.persistentVolume.storageClass.name }}
{{- .Values.persistentVolume.storageClass.name | trunc 63 | trimSuffix "-" | lower }}
{{- else if (default false .Values.persistentVolume.storageClass.perRelease) }}
{{- printf "azurefile-csi-%s-%s-rmq" (include "kubeit-rabbit-chart.tenantName" .) .Release.Name | trunc 63 | trimSuffix "-" | lower }}
{{- else }}
{{- /* Backwards compatible default (legacy): per-tenant StorageClass name */ -}}
{{- printf "azurefile-csi-%s-rmq" (include "kubeit-rabbit-chart.tenantName" .) | trunc 63 | trimSuffix "-" | lower }}
{{- end }}
{{- end }}
