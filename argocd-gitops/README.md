# Grafana con Argo CD y Kubernetes (GitOps)

Despliegue automatizado de **Grafana** en **Minikube** con **Argo CD**. Este repositorio es la **fuente de verdad**: todo cambio que se suba a `argocd-gitops/manifests/` se sincroniza automáticamente con el clúster.

## Estructura

```
argocd-gitops/
├── manifests/
│   ├── deployment.yml     # 2 réplicas, labels/selectors, requests/limits, puerto 3000
│   ├── service.yml        # Service NodePort (30301)
│   └── hpa.yml            # HPA: mínimo 2, máximo 5, CPU 50 %
├── application.yaml       # Aplicación de Argo CD con Automated Sync
└── README.md
```

## 1. Preparar el clúster

```bash
minikube start --driver=docker
minikube status
kubectl config use-context minikube
minikube addons enable metrics-server
```

## 2. Instalar Argo CD

```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl get pods -n argocd
```

## 3. Acceder a Argo CD

```bash
kubectl port-forward svc/argocd-server -n argocd 8089:443
```

Abrir https://localhost:8089. Usuario `admin`. Contraseña (PowerShell):

```powershell
$p = kubectl get secret argocd-initial-admin-secret -n argocd -o jsonpath="{.data.password}"
[System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($p))
```

## 4. Crear la aplicación

```bash
kubectl apply -f argocd-gitops/application.yaml -n argocd
kubectl get all,hpa -n grafana-gitops
```

## 5. Acceder a Grafana

```bash
minikube service grafana-svc -n grafana-gitops
```

Usuario `admin`, contraseña `admin123`.

## 6. Probar GitOps

Cambiar la imagen en `manifests/deployment.yml` a `grafana/grafana:11.4.0`, hacer commit y push. Argo CD detecta el cambio (cada ~3 minutos) y actualiza el clúster sin `kubectl apply`.

**Self-heal:** si se borra un recurso a mano, Argo CD lo vuelve a crear.

```bash
kubectl delete svc grafana-svc -n grafana-gitops
kubectl get svc -n grafana-gitops
```

## 7. Probar el HPA

```bash
kubectl run carga -n grafana-gitops --image=busybox --restart=Never -- /bin/sh -c "while true; do wget -q -O- http://grafana-svc:3000/api/health; done"
kubectl get hpa -n grafana-gitops -w
kubectl delete pod carga -n grafana-gitops
```

> `application.yaml` ignora `/spec/replicas` del Deployment para que Argo CD no regrese a 2 las réplicas que sube el HPA.

## Conceptos

- **GitOps:** Git es la única fuente de verdad del estado del clúster.
- **Argo CD:** herramienta de entrega continua que compara el repositorio con el clúster y los sincroniza.
- **Automated Sync:** aplica los cambios del repositorio sin intervención manual.
- **Prune:** elimina del clúster lo que se borró del repositorio.
- **Self-heal:** revierte los cambios hechos a mano en el clúster.

## Limpieza

```bash
kubectl delete -f argocd-gitops/application.yaml -n argocd
kubectl delete namespace grafana-gitops
kubectl delete namespace argocd
```
