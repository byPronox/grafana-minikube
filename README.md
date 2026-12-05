# Grafana en Minikube con Deployment y ReplicaSet

Despliegue de **Grafana** en un cluster local de **Minikube**, usando un **Deployment** (que gestiona un **ReplicaSet**), un **HorizontalPodAutoscaler** (mínimo 2, máximo 5 pods) y un **Service NodePort** para exponerlo vía web.

> **Tarea 2 – GitOps con Argo CD:** ver la carpeta [`argocd-gitops/`](argocd-gitops/README.md).
>
> **Tarea 3 – Despliegue progresivo con Argo Rollouts (Canary y Blue-Green):** ver la carpeta [`argo-rollouts/`](argo-rollouts/README.md).

## Estructura

```
k8s/                          # Tarea 1: Deployment y ReplicaSet
├── grafana-deployment.yaml   # Deployment (arranca con 2 réplicas)
├── grafana-hpa.yaml          # Autoescalado: mínimo 2, máximo 5 pods
└── grafana-service.yaml      # Service NodePort (puerto 30300)
argocd-gitops/                # Tarea 2: despliegue con Argo CD (GitOps)
├── manifests/
│   ├── deployment.yml
│   ├── service.yml
│   └── hpa.yml
├── application.yaml
└── README.md
argo-rollouts/                # Tarea 3: Argo Rollouts (Canary y Blue-Green)
├── 00-namespace.yaml
├── canary/
│   ├── rollout.yaml
│   └── service.yaml
├── bluegreen/
│   ├── rollout.yaml
│   ├── service-active.yaml
│   └── service-preview.yaml
└── README.md
```

## Requisitos

- Docker Desktop
- Minikube
- kubectl

## Pasos

### 1. Iniciar Minikube

```bash
minikube start --driver=docker
kubectl get nodes
```

### 2. Activar métricas (necesario para el autoescalado)

```bash
minikube addons enable metrics-server
```

### 3. Desplegar Grafana

```bash
kubectl apply -f k8s/
```

### 4. Verificar Deployment, ReplicaSet, Pods y HPA

```bash
kubectl get deployments
kubectl get rs
kubectl get pods -o wide
kubectl get svc
kubectl get hpa
```

El Deployment `grafana` crea automáticamente un ReplicaSet (`grafana-xxxxxxx`). El HPA mantiene entre 2 y 5 pods según el uso de CPU.

### 5. Exponer a la web

```bash
minikube service grafana-svc
```

Se abre el navegador con la URL de Grafana (en Windows deja esa terminal abierta).
Usuario: `admin` — Contraseña: `admin123`

Alternativa:

```bash
kubectl port-forward svc/grafana-svc 3000:3000
```

y abrir http://localhost:3000

## Pruebas de los conceptos

### Autorreparación (ReplicaSet)

Borrar un pod y ver cómo el ReplicaSet crea otro automáticamente:

```bash
kubectl get pods
kubectl delete pod <nombre-de-un-pod>
kubectl get pods
```

### Autoescalado (HPA: mínimo 2, máximo 5)

```bash
kubectl get hpa
```

Generar carga para que el HPA cree más pods:

```bash
kubectl run carga --image=busybox --restart=Never -- /bin/sh -c "while true; do wget -q -O- http://grafana-svc:3000/api/health; done"
kubectl get hpa -w
```

Cuando el CPU pase del 50%, el número de réplicas sube (máximo 5). Al detener la carga, baja de nuevo a 2 tras unos minutos:

```bash
kubectl delete pod carga
```

### Rolling update y rollback (Deployment)

```bash
kubectl set image deployment/grafana grafana=grafana/grafana:11.4.0
kubectl rollout status deployment/grafana
kubectl get rs          # aparece un ReplicaSet nuevo y el viejo queda en 0
kubectl rollout history deployment/grafana
kubectl rollout undo deployment/grafana
```

## Conceptos

- **Pod:** unidad mínima de Kubernetes; contiene el contenedor de Grafana.
- **ReplicaSet:** garantiza que siempre exista el número deseado de pods. Si uno falla o se elimina, crea otro.
- **Deployment:** administra los ReplicaSets. Permite escalar, actualizar versiones sin caída (rolling update) y volver a una versión anterior (rollback).
- **HorizontalPodAutoscaler (HPA):** ajusta automáticamente el número de réplicas del Deployment según el uso de CPU, entre un mínimo (2) y un máximo (5).
- **Service NodePort:** expone los pods fuera del cluster y balancea el tráfico entre ellos.

## Usos

**Grafana:**
- Dashboards de monitoreo de servidores, aplicaciones y bases de datos.
- Visualización de métricas de Prometheus, InfluxDB, Elasticsearch, MySQL, etc.
- Alertas cuando una métrica supera un umbral (CPU, memoria, errores).
- Monitoreo del propio cluster de Kubernetes.

**Deployment + ReplicaSet:**
- Alta disponibilidad: si un pod cae, el servicio sigue respondiendo.
- Escalar horizontalmente ante más carga, de forma automática con el HPA.
- Actualizar versiones sin dejar el servicio caído y revertir si algo falla.

## Limpieza

```bash
kubectl delete -f k8s/
minikube stop
```
