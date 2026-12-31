{{- define "publicationmapper.labels" -}}
app.kubernetes.io/name: publicationmapper
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}

{{/* `component: web` keeps the Service and the Deployment off the migration pod. */}}
{{- define "publicationmapper.webSelectorLabels" -}}
app.kubernetes.io/name: publicationmapper
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: web
{{- end }}

{{/* Pod settings that the web pod and the migration pod share. */}}
{{- define "publicationmapper.podSpec" -}}
automountServiceAccountToken: false
{{- with .Values.imagePullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
nodeSelector:
  {{- toYaml .Values.nodeSelector | nindent 2 }}
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
{{- end }}

{{/* Container settings that both share. */}}
{{- define "publicationmapper.container" -}}
image: {{ printf "%s@%s" .Values.image.repository (required "image.digest is required" .Values.image.digest) | quote }}
imagePullPolicy: {{ .Values.image.pullPolicy }}
securityContext:
  allowPrivilegeEscalation: false
  capabilities:
    drop: [ALL]
env:
  - name: DATABASE_URL
    valueFrom:
      secretKeyRef:
        name: publicationmapper-db
        key: DATABASE_URL
envFrom:
  - secretRef:
      name: publicationmapper
{{- end }}
