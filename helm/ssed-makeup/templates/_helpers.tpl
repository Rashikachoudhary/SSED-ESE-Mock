{{- define "ssed-makeup.fullname" -}}
{{ .Release.Name }}
{{- end }}

{{- define "ssed-makeup.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}
