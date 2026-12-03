{{/*
SPDX-FileCopyrightText: 2026 coRAN LABS Private Limited
SPDX-FileCopyrightText: 2026 TOSSI Foundation
SPDX-License-Identifier: Apache-2.0

Shared pieces of the TOSSI Core chart.
*/}}

{{/* labels of one component: tossi.labels (list "amf" $) */}}
{{- define "tossi.labels" -}}
app: {{ index . 0 }}
app.kubernetes.io/name: {{ index . 0 }}
app.kubernetes.io/part-of: tossi-core
app.kubernetes.io/instance: {{ (index . 1).Release.Name }}
{{- end }}

{{- define "tossi.selector" -}}
app: {{ index . 0 }}
app.kubernetes.io/instance: {{ (index . 1).Release.Name }}
{{- end }}

{{/* the cluster DNS name of a Service in this release's namespace */}}
{{- define "tossi.fqdn" -}}
{{ index . 0 }}.{{ (index . 1).Release.Namespace }}.svc.cluster.local
{{- end }}

{{- define "tossi.nrfUri" -}}https://nrf:29510{{- end }}
{{- define "tossi.storeUri" -}}http://webui:5001{{- end }}
{{- define "tossi.mongoUri" -}}mongodb://mongodb:27017/?replicaSet=rs0{{- end }}

{{/* the SBI block every control-plane NF reads: tossi.sbi (list "amf" 29518) */}}
{{- define "tossi.sbi" -}}
sbi:
  scheme: https
  bindingIPv4: 0.0.0.0
  registerIPv4: {{ index . 0 }}
  port: {{ index . 1 }}
  tls:
    pem: /var/run/certs/tls.crt
    key: /var/run/certs/tls.key
{{- end }}

{{/* the loggers every NF of the family reads, all at one level */}}
{{- define "tossi.logger" -}}
logger:
{{- range list "AMF" "AUSF" "NAS" "NGAP" "NRF" "NSSF" "NamfCommunication" "NamfEventExposure" "NsmfPDUSession" "NudrDataRepository" "OpenApi" "PCF" "SMF" "UDM" "UDR" "Util" "WEBUI" }}
  {{ . }}: {debugLevel: {{ $.Values.log_level }}}
{{- end }}
{{- end }}

{{/* fields every NF shares: load in the NRF heartbeat (the NWDAF's NF_LOAD), the store, the NRF */}}
{{- define "tossi.common" -}}
nrfUri: {{ include "tossi.nrfUri" . }}
webuiUri: {{ include "tossi.storeUri" . }}
enableNfLoadReport: {{ .Values.nf_load_report }}
nfLoadCpus: 2
{{- end }}

{{/*
An init container that waits for TCP endpoints: tossi.waitFor (list $ "wait-deps" (list "nrf:29510" "mongodb:27017"))
*/}}
{{- define "tossi.waitFor" -}}
{{- $ := index . 0 }}
- name: {{ index . 1 }}
  image: {{ $.Values.images.pod_init }}
  imagePullPolicy: {{ $.Values.images.pull_policy }}
  command: ["sh", "-c"]
  args:
    - |
      for target in {{ join " " (index . 2) }}; do
        host=${target%:*}; port=${target#*:}
        until nc -z -w 2 "$host" "$port"; do echo "waiting for $target"; sleep 3; done
      done
{{- end }}

{{/*
The NF's TLS material: its certificate and key from its Secret, the core CA, and a trust bundle (system roots + the
core CA) that Go clients read through SSL_CERT_FILE. tossi.certsInit $
*/}}
{{- define "tossi.certsInit" -}}
- name: certs
  image: {{ .Values.images.pod_init }}
  imagePullPolicy: {{ .Values.images.pull_policy }}
  command: ["sh", "-ec"]
  args:
    - |
      cp /tls-in/tls.crt /tls-in/tls.key /tls-in/ca.crt /var/run/certs/
      roots=""
      for f in /etc/ssl/certs/ca-certificates.crt /etc/pki/tls/certs/ca-bundle.crt /etc/ssl/cert.pem; do
        [ -f "$f" ] && { roots="$f"; break; }
      done
      cat $roots /tls-in/ca.crt > /var/run/certs/ca-bundle.crt
      chmod 0644 /var/run/certs/*
  volumeMounts:
    - {name: tls-in, mountPath: /tls-in, readOnly: true}
    - {name: certs, mountPath: /var/run/certs}
{{- end }}

{{- define "tossi.certsEnv" -}}
- {name: SSL_CERT_FILE, value: /etc/ssl/certs/ca-certificates.crt}
- {name: SSL_CERT_DIR, value: /etc/ssl/certs}
{{- end }}

{{- define "tossi.certsMounts" -}}
- {name: certs, mountPath: /var/run/certs, readOnly: true}
- {name: certs, mountPath: /etc/ssl/certs/ca-certificates.crt, subPath: ca-bundle.crt, readOnly: true}
- {name: certs, mountPath: /etc/ssl/cert.pem, subPath: ca-bundle.crt, readOnly: true}
{{- end }}

{{/* volumes for the above: tossi.certsVolumes "amf" */}}
{{- define "tossi.certsVolumes" -}}
- name: certs
  emptyDir: {}
- name: tls-in
  projected:
    sources:
      - secret: {name: {{ . }}-tls, items: [{key: tls.crt, path: tls.crt}, {key: tls.key, path: tls.key}]}
      - secret: {name: core-ca, items: [{key: ca.crt, path: ca.crt}]}
{{- end }}

{{/* TCP probes on one port: tossi.tcpProbes 29518 */}}
{{- define "tossi.tcpProbes" -}}
startupProbe: {tcpSocket: {port: {{ . }}}, periodSeconds: 5, failureThreshold: 120}
readinessProbe: {tcpSocket: {port: {{ . }}}, periodSeconds: 10, failureThreshold: 3}
livenessProbe: {tcpSocket: {port: {{ . }}}, periodSeconds: 10, failureThreshold: 6}
{{- end }}

{{/* the UE pools of every DNN, as a list */}}
{{- define "tossi.uePools" -}}
{{- $p := list }}{{ range .Values.network.dnns }}{{ $p = append $p .ue_pool }}{{ end }}{{ toJson $p }}
{{- end }}
