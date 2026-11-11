# Grafana en Minikube con Deployment y ReplicaSet

Despliegue de **Grafana** en un cluster local de **Minikube**, usando un **Deployment** (que gestiona un **ReplicaSet** de 3 pods) y un **Service NodePort** para exponerlo vía web.

## Estructura

```
k8s/
├── grafana-deployment.yaml   # Deployment con 3 réplicas
└── grafana-service.yaml      # Service NodePort (puerto 30300)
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

### 2. Desplegar Grafana

```bash
kubectl apply -f k8s/grafana-deployment.yaml
kubectl apply -f k8s/grafana-service.yaml
```

### 3. Verificar Deployment, ReplicaSet y Pods

```bash
kubectl get deployments
kubectl get rs
kubectl get pods -o wide
kubectl get svc
```

El Deployment `grafana` crea automáticamente un ReplicaSet (`grafana-xxxxxxx`) que mantiene 3 pods en ejecución.

### 4. Exponer a la web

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

### Escalado

```bash
kubectl scale deployment grafana --replicas=5
kubectl get rs
kubectl get pods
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
- **Service NodePort:** expone los pods fuera del cluster y balancea el tráfico entre ellos.

## Usos

**Grafana:**
- Dashboards de monitoreo de servidores, aplicaciones y bases de datos.
- Visualización de métricas de Prometheus, InfluxDB, Elasticsearch, MySQL, etc.
- Alertas cuando una métrica supera un umbral (CPU, memoria, errores).
- Monitoreo del propio cluster de Kubernetes.

**Deployment + ReplicaSet:**
- Alta disponibilidad: si un pod cae, el servicio sigue respondiendo.
- Escalar horizontalmente ante más carga.
- Actualizar versiones sin dejar el servicio caído y revertir si algo falla.

## Limpieza

```bash
kubectl delete -f k8s/
minikube stop
```