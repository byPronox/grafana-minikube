# Despliegue progresivo con Argo Rollouts (Canary y Blue-Green)

Liberación gradual de nuevas versiones en **Minikube** con **Argo Rollouts**, usando un recurso `Rollout` en lugar de un `Deployment`, con las estrategias **Canary** (incrementos del 20 %) y **Blue-Green**, promoción manual y rollback.

Se usa la aplicación de ejemplo oficial `argoproj/rollouts-demo`, que muestra en el navegador de qué versión viene cada respuesta (por color):

| Versión | Imagen |
|---|---|
| v1 | `argoproj/rollouts-demo:blue` |
| v2 | `argoproj/rollouts-demo:yellow` |
| v3 (con problema simulado) | `argoproj/rollouts-demo:red` |

## Estructura

```
argo-rollouts/
├── 00-namespace.yaml          # Namespace rollouts-demo
├── canary/
│   ├── rollout.yaml           # Rollout Canary: 5 réplicas, pasos de 20 %
│   └── service.yaml           # NodePort 30310
├── bluegreen/
│   ├── rollout.yaml           # Rollout Blue-Green con promoción manual
│   ├── service-active.yaml    # Servicio activo (usuarios), NodePort 30320
│   └── service-preview.yaml   # Servicio de preview (validación), NodePort 30321
└── README.md
```

## 1. Preparar el clúster

```powershell
minikube start --driver=docker
minikube status
```

## 2. Instalar Argo Rollouts

```powershell
kubectl create namespace argo-rollouts
kubectl apply -n argo-rollouts -f https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml
kubectl get pods -n argo-rollouts
```

Plugin de kubectl (Windows, PowerShell):

```powershell
mkdir C:\tools
Invoke-WebRequest -Uri https://github.com/argoproj/argo-rollouts/releases/latest/download/kubectl-argo-rollouts-windows-amd64 -OutFile C:\tools\kubectl-argo-rollouts.exe
$u = [Environment]::GetEnvironmentVariable("Path","User")
[Environment]::SetEnvironmentVariable("Path", "$u;C:\tools", "User")
```

Cerrar y abrir PowerShell, y verificar:

```powershell
kubectl argo rollouts version
```

Dashboard web (en otra terminal): `kubectl argo rollouts dashboard` → http://localhost:3100

## 3. Estrategia Canary

```powershell
kubectl apply -f argo-rollouts/00-namespace.yaml
kubectl apply -f argo-rollouts/canary/
kubectl argo rollouts get rollout canary-demo -n rollouts-demo
minikube service canary-svc -n rollouts-demo
```

Pasos configurados: **20 % → pausa manual → 40 % → pausa 60 s → 60 % → pausa 60 s → 80 % → pausa manual → 100 %**. Al no usar un service mesh, el porcentaje se logra con la proporción de pods: con 5 réplicas, cada pod equivale al 20 %.

Liberar v2:

```powershell
kubectl argo rollouts set image canary-demo canary-demo=argoproj/rollouts-demo:yellow -n rollouts-demo
kubectl argo rollouts get rollout canary-demo -n rollouts-demo --watch
```

Promoción manual (en cada pausa indefinida):

```powershell
kubectl argo rollouts promote canary-demo -n rollouts-demo
```

### Rollback (problema simulado)

Se libera v3 y se simula que presenta errores al 20 %:

```powershell
kubectl argo rollouts set image canary-demo canary-demo=argoproj/rollouts-demo:red -n rollouts-demo
kubectl argo rollouts abort canary-demo -n rollouts-demo      # Detiene y devuelve el 100 % a la versión estable
kubectl argo rollouts undo canary-demo -n rollouts-demo       # Regresa la definición a la revisión anterior (v2)
kubectl argo rollouts get rollout canary-demo -n rollouts-demo
```

## 4. Estrategia Blue-Green

```powershell
kubectl apply -f argo-rollouts/bluegreen/
kubectl argo rollouts get rollout bluegreen-demo -n rollouts-demo
minikube service bluegreen-active -n rollouts-demo
minikube service bluegreen-preview -n rollouts-demo
```

Liberar v2 (queda en **preview**, los usuarios siguen en v1):

```powershell
kubectl argo rollouts set image bluegreen-demo bluegreen-demo=argoproj/rollouts-demo:yellow -n rollouts-demo
kubectl argo rollouts get rollout bluegreen-demo -n rollouts-demo
```

Promoción manual (el servicio activo cambia a v2):

```powershell
kubectl argo rollouts promote bluegreen-demo -n rollouts-demo
```

Rollback a v1:

```powershell
kubectl argo rollouts undo bluegreen-demo -n rollouts-demo
kubectl argo rollouts promote bluegreen-demo -n rollouts-demo
```

## Comandos útiles

| Acción | Comando |
|---|---|
| Ver estado | `kubectl argo rollouts get rollout <nombre> -n rollouts-demo --watch` |
| Promover | `kubectl argo rollouts promote <nombre> -n rollouts-demo` |
| Promover todo de golpe | `kubectl argo rollouts promote <nombre> --full -n rollouts-demo` |
| Abortar | `kubectl argo rollouts abort <nombre> -n rollouts-demo` |
| Rollback | `kubectl argo rollouts undo <nombre> -n rollouts-demo` |
| Listar rollouts | `kubectl argo rollouts list rollouts -n rollouts-demo` |

## Limpieza

```powershell
kubectl delete namespace rollouts-demo
kubectl delete namespace argo-rollouts
```
