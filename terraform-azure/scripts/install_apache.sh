#!/bin/bash
# Se ejecuta automáticamente al primer arranque de la VM (custom_data / cloud-init)
sudo apt update
sudo apt install apache2 -y

# Página de inicio personalizada para comprobar el despliegue
cat <<HTML | sudo tee /var/www/html/index.html > /dev/null
<!DOCTYPE html>
<html lang="es">
<head><meta charset="UTF-8"><title>TechUStart - Servidor de desarrollo</title></head>
<body style="font-family: Arial, sans-serif; text-align: center; margin-top: 80px;">
  <h1>TechUStart</h1>
  <h2>Servidor de desarrollo creado con Terraform en Azure</h2>
  <p>Apache instalado automaticamente con custom_data</p>
  <p>Servidor: $(hostname)</p>
</body>
</html>
HTML

sudo systemctl enable apache2
sudo systemctl restart apache2
