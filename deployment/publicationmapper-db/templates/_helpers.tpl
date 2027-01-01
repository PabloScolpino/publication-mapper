{{- define "publicationmapper-db.selectorLabels" -}}
app.kubernetes.io/name: publicationmapper-db
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "publicationmapper-db.labels" -}}
{{ include "publicationmapper-db.selectorLabels" . }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}
