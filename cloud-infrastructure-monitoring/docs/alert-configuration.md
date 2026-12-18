# Alerting & Alertmanager Configuration Guide

## 1. Alert Rules Summary (`prometheus/alerts.yml`)

| Alert Name | Condition (PromQL) | Duration (`for`) | Severity |
| :--- | :--- | :--- | :--- |
| `HighCPUUsage` | `100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100) > 80` | `2m` | `warning` |
| `HighMemoryUsage` | `(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85` | `2m` | `warning` |
| `HighDiskUsage` | `(1 - (node_filesystem_avail_bytes{...} / node_filesystem_size_bytes{...})) * 100 > 85` | `2m` | `warning` |
| `NodeExporterDown` | `up{job="node-exporter"} == 0` | `1m` | `critical` |
| `ServerMonitoringFailure` | `up{job="node-exporter"} == 0 or absent(up{job="node-exporter"})` | `3m` | `critical` |

## 2. Alertmanager Routing & Grouping (`alertmanager/alertmanager.yml`)
- **`group_by: ["alertname", "severity", "instance"]`**: Bundles related alerts for the same host/rule into one notification instead of flooding engineers.
- **`group_wait: 30s`** (or `10s` for `critical`): Waits briefly to collect simultaneous alerts before sending the initial notification.
- **`group_interval: 5m`**: Minimum wait before sending updates about newly added alerts in an already-open group.
- **`repeat_interval: 4h`** (or `1h` for `critical`): Re-notifies if an unresolved incident remains firing.
- **`inhibit_rules`**: Suppresses `NodeExporterDown` when `ServerMonitoringFailure` is already firing for the same `instance`, reducing alert fatigue.

## 3. Running Without Email Credentials (Default Mode)
By default, `alertmanager/alertmanager.yml` uses the `cloud-support-default` and `cloud-support-critical` receivers without external SMTP dependencies. This guarantees the stack starts cleanly out-of-the-box and lets you inspect all firing/resolved alerts in the **Alertmanager Web UI** (`http://localhost:9093`).

## 4. How to Enable Email Notifications Securely
Never commit SMTP passwords or app passwords to Git. Follow these steps when you are ready to enable real email notifications:

1. Create an **App Password** (for Gmail/Outlook) or an **AWS SES SMTP credential** (recommended in AWS production).
2. Add your real SMTP values to `.env` (which is ignored by `.gitignore`):
   ```ini
   SMTP_SMARTHOST=smtp.gmail.com:587
   SMTP_FROM=your-monitoring-alert@example.com
   SMTP_AUTH_USERNAME=your-monitoring-alert@example.com
   SMTP_AUTH_PASSWORD=your_16_char_app_password
   ALERT_EMAIL_TO=oncall-engineer@example.com
   ```
3. Render `alertmanager/alertmanager.email.yml.template` into `alertmanager/alertmanager.yml` locally using `envsubst` (from `gettext-base`), or mount the rendered file outside Git tracking:
   ```bash
   sudo apt-get install -y gettext-base
   set -a && source .env && set +a
   envsubst < alertmanager/alertmanager.email.yml.template > alertmanager/alertmanager.yml
   docker compose restart alertmanager
   ```
4. Validate the rendered Alertmanager configuration inside the container:
   ```bash
   docker exec monitoring-alertmanager amtool check-config /etc/alertmanager/alertmanager.yml
   ```
5. Restore the credential-free `alertmanager/alertmanager.yml` before pushing changes to GitHub (`git checkout -- alertmanager/alertmanager.yml`).
