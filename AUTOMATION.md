# EasyCRUD: fully automated deployment on AWS (Mumbai)

## What gets created

| Stack | Resources |
|---|---|
| `terraform/infra` | EKS cluster, 2 Ubuntu worker nodes, add-ons, RDS MySQL, ECR, S3 backup bucket, IAM roles |
| `terraform/platform` | Load balancer controller, storage class, Jenkins and its 2 pipeline jobs, ConfigMap, Secret, RBAC |
| Jenkins pipelines | Deployments, Services, HPA, PDB, Ingress, backup CronJob |

No server is created by hand. There is no agent server: each build runs in a temporary pod.

## 1. Prepare the laptop (once)
Install **Git** (on Windows use *Git Bash* for all commands), **AWS CLI v2**, **Terraform 1.10 or newer** and **kubectl**.

```bash
aws configure          # region ap-south-1. Never share or commit the keys.
git clone -b full-automation https://github.com/sanikaparge/EasyCRUD-Updated.git
cd EasyCRUD-Updated
```
The IAM user needs permission to create EKS, EC2, IAM, RDS, ECR and S3 resources.

## 2. Create everything
```bash
bash scripts/deploy.sh
```
Terraform shows a plan twice; read it and type `yes`. Expect a wait of roughly 20 to 30 minutes.

## 3. Open Jenkins
Use the printed URL, user `admin`, password from:
```bash
bash scripts/jenkins-password.sh
```
Jenkins only accepts your current public IP. If your network changes, run `bash scripts/deploy.sh` again.
The page uses plain HTTP, so use it for this lab only.

## 4. Run the pipelines (this order)
1. `easycrud-backend` → **Build Now**
2. `easycrud-frontend` → **Build Now**

The first build is slower because images are downloaded.

## 5. Open the application
```bash
kubectl get ingress easycrud -n easycrud
```
Open `http://<ADDRESS>`. A new load balancer can take a few minutes to respond.

## 6. Check each feature
```bash
kubectl get nodes
kubectl get pods,svc,ingress,hpa,pdb,cronjob -n easycrud -o wide
kubectl get configmap app-config -n easycrud -o yaml
kubectl describe secret db-secret -n easycrud
kubectl get pvc,pv -A
kubectl top pods -n easycrud
```

## 7. Backup and restore
```bash
bash scripts/backup-now.sh                 # backup now (also runs daily at 02:00 IST)
bash scripts/restore.sh <file>.sql.gz      # restore one backup
```
RDS also keeps its own automated backup (1 day by default).

## 8. Delete everything
```bash
bash scripts/destroy.sh
```
Run it from the same branch. It deletes the database **and the backups**. Download any you need first.
Check the AWS billing page afterwards. Resources from earlier manual setups are not touched.

## Troubleshooting

| Symptom | Check |
|---|---|
| Ubuntu AMI parameter not found | Change `k8s_version` in `terraform/infra/variables.tf` |
| RDS rejects backup retention | Set `db_backup_retention_days = 0` |
| Jenkins pod not ready | `kubectl get pods -n jenkins` and `kubectl describe pod jenkins-0 -n jenkins` |
| Jenkins URL does not open | Your IP changed, or DNS is not ready |
| Build pod stays Pending | `kubectl describe pod -n jenkins <pod>` (node capacity) |
| No application address | `kubectl describe ingress easycrud -n easycrud` |
| Backend not ready | `kubectl logs deploy/backend -n easycrud` |

## Known limits (lab setup)
- HTTP only; no domain or TLS certificate.
- The application has no login, so anyone with the URL can add or delete students.
- The image build container is privileged.
- RDS is a single instance. Jenkins is a single pod.
- Terraform state contains the database password; keep the state bucket private.
