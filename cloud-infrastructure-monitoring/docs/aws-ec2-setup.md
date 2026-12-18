# AWS EC2 Deployment & Security Guide

This beginner-friendly guide walks through deploying the monitoring stack on an **AWS EC2 Ubuntu Linux** instance safely and cost-effectively.

---

## Step 1: Create an AWS Account
1. Go to [https://aws.amazon.com](https://aws.amazon.com) and click **Create an AWS Account**.
2. Complete email verification, root user password setup, contact details, and payment verification (AWS Free Tier requires a valid card, though Free Tier-eligible resources remain \$0/month within limits).
3. **Best Practice**: Enable **Multi-Factor Authentication (MFA)** on your AWS Root Account and set up an **AWS Billing Alarm** (e.g., \$5 threshold) in **Billing and Cost Management → Budgets**.

## Step 2: Launch an Ubuntu EC2 Instance
1. Open the **AWS Management Console** and navigate to **EC2 → Instances → Launch instances**.
2. **Name**: `cloud-monitoring-ubuntu-server`.
3. **AMI (Application and OS Images)**: Select **Ubuntu** → **Ubuntu Server 24.04 LTS (HVM), SSD Volume Type** (64-bit x86).

## Step 3: Select an Appropriate Instance Type
- **Free Tier Testing**: `t2.micro` or `t3.micro` (1 vCPU, 1 GB RAM) — sufficient for running the monitoring stack alone.
- **Recommended for Load Simulation**: `t3.small` (2 vCPU, 2 GB RAM) — prevents out-of-memory errors during heavy CPU/RAM incident simulations.
- **Storage**: 15–20 GB `gp3` EBS root volume (Free Tier covers up to 30 GB total EBS storage).

## Step 4: Configure a Key Pair
1. Under **Key pair (login)**, click **Create new key pair**.
2. Name it (e.g., `monitoring-ec2-key`), select **RSA** and **.pem** format.
3. Save the downloaded `.pem` file securely on your machine—**never** commit `.pem` files to GitHub.
4. On Linux/macOS/Git Bash, restrict key permissions:
   ```bash
   chmod 400 ~/Downloads/monitoring-ec2-key.pem
   ```

## Step 5: Configure Security Groups (Critical Security Controls)
Never leave SSH or monitoring dashboards open to `0.0.0.0/0` in production or shared environments.

1. Under **Network settings**, select **Create security group**.
2. Add inbound rules restricted to **My IP** (your current public IPv4 `/32`):
   - **SSH (TCP 22)** → Source: **My IP** (`<YOUR_IP>/32`)
   - **Grafana (TCP 3000)** → Source: **My IP** (only if accessing directly; better yet, keep port 3000 closed in the Security Group and use an SSH tunnel!)
   - **Prometheus (TCP 9090)** → Source: **My IP** (or keep closed and use SSH tunnel)
   - **Alertmanager (TCP 9093)** → Source: **My IP** (or keep closed and use SSH tunnel)
3. **Do NOT expose port 9100 (Node Exporter)** publicly—Prometheus scrapes `node-exporter:9100` internally over Docker's `monitoring-net`.

> **Recommended Extra-Secure Pattern (SSH Port Forwarding)**:
> Open **only TCP 22 (SSH)** to **My IP** in your AWS Security Group, set `BIND_IP=127.0.0.1` in `.env`, and forward ports locally over SSH:
> ```bash
> ssh -i ~/Downloads/monitoring-ec2-key.pem -L 3000:localhost:3000 -L 9090:localhost:9090 -L 9093:localhost:9093 ubuntu@<EC2_PUBLIC_IP>
> ```
> Then open `http://localhost:3000` in your browser—zero monitoring ports exposed to the internet!

## Step 6: Connect Using SSH
```bash
ssh -i ~/Downloads/monitoring-ec2-key.pem ubuntu@<EC2_PUBLIC_IP>
```

## Step 7: Update Ubuntu
```bash
sudo apt-get update && sudo apt-get upgrade -y
```

## Step 8: Upload This Project
Option A — Clone from your Git repository:
```bash
git clone <your-repo-url>
cd cloud-infrastructure-monitoring
```
Option B — Copy from your local computer via `scp`:
```bash
scp -i ~/Downloads/monitoring-ec2-key.pem -r ./cloud-infrastructure-monitoring ubuntu@<EC2_PUBLIC_IP>:~/
ssh -i ~/Downloads/monitoring-ec2-key.pem ubuntu@<EC2_PUBLIC_IP>
cd ~/cloud-infrastructure-monitoring
```

## Step 9: Install Docker & Dependencies
```bash
chmod +x scripts/*.sh
./scripts/install_dependencies.sh
newgrp docker
```

## Step 10: Configure `.env` & Start the Monitoring Stack
```bash
cp .env.example .env
nano .env   # Change GRAFANA_ADMIN_PASSWORD to a strong secret!
./scripts/start_monitoring.sh
```

## Step 11: Access Grafana
- Via Security Group (restricted to My IP): `http://<EC2_PUBLIC_IP>:3000`
- Via SSH Tunnel: `http://localhost:3000`
- Log in with the credentials configured in `.env`. Open **Dashboards → Infrastructure Monitoring → AWS EC2 Linux Server Monitoring Dashboard**.

## Step 12: Access Prometheus
- Open `http://<EC2_PUBLIC_IP>:9090` (or `http://localhost:9090` over SSH tunnel).
- Verify **Status → Targets** shows `prometheus` and `node-exporter` as **UP**.

## Step 13: Verify Monitoring
```bash
docker compose ps
./scripts/check_server_health.sh
./scripts/generate_incident_report.sh
```

## Step 14: Stop Services
```bash
./scripts/stop_monitoring.sh
```

## Step 15: Avoid Unnecessary AWS Charges
When you finish testing or practicing incident simulations:
1. **Stop** the EC2 instance (`Instance state → Stop instance`) if you want to resume later (EBS storage still incurs minimal charges beyond Free Tier 30 GB).
2. **Terminate** the EC2 instance (`Instance state → Terminate instance`) when completely done to stop all compute and attached EBS charges (verify `Delete on termination` is enabled for the root EBS volume).
3. Release any unused **Elastic IPs** (`EC2 → Network & Security → Elastic IPs`), as unassociated Elastic IPs incur hourly charges.
