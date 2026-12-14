#!/bin/bash
# Gato OS - instala o NVIDIA 470.256.02 (Quadro K420) corrigido para o kernel 7.
# Uso: sudo bash instalar-nvidia.sh   e depois reiniciar.
# Desfazer: sudo gato-nvidia-desfazer
set -euo pipefail
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo."; exit 1; }
AQUI=$(cd "$(dirname "$0")" && pwd)
ORIG="$AQUI/driver/NVIDIA-Linux-x86_64-470.256.02"
DEST=/opt/gato-nvidia
[ -x "$ORIG/nvidia-installer" ] || { echo "Driver não encontrado em $ORIG"; exit 1; }
[ -d "/lib/modules/$(uname -r)/build" ] || { echo "Faltam os headers do kernel $(uname -r)"; exit 1; }

echo "== 1/4 Copiando o driver"
rm -rf "$DEST"
cp -r "$ORIG" "$DEST"
chown -R root:root "$DEST"
chmod -R go-w "$DEST"

echo "== 2/4 Comando de desfazer"
cat > /usr/local/sbin/gato-nvidia-desfazer <<'X'
#!/bin/bash
# Gato OS - remove o driver NVIDIA 470 e volta ao nouveau.
[ "$(id -u)" -eq 0 ] || { echo "Rode com sudo."; exit 1; }
systemctl disable gato-nvidia-instalar.service 2>/dev/null
command -v nvidia-uninstall >/dev/null && nvidia-uninstall --silent
rm -f /etc/modprobe.d/gato-nvidia.conf /etc/X11/xorg.conf.d/20-gato-nvidia.conf \
      /etc/X11/xorg.conf.d/10-sem-gpu-duplicada.conf \
      /etc/environment.d/60-gato-nvidia.conf /etc/xdg/autostart/gato-nvidia.desktop \
      /etc/systemd/system/gato-nvidia-instalar.service
systemctl daemon-reload
update-initramfs -u -k all
echo "Pronto. Reinicie para voltar ao driver nouveau."
X
chmod 755 /usr/local/sbin/gato-nvidia-desfazer

echo "== 3/4 Instalação na próxima inicialização"
cat > /usr/local/sbin/gato-nvidia-instalar <<'X'
#!/bin/bash
# Roda uma única vez, antes da tela de login. Se falhar, volta ao nouveau.
systemctl disable gato-nvidia-instalar.service
placa_ok() {
    nvidia-smi
    local rc=$?
    # 14 = aviso "infoROM is corrupted": o driver carregou e a placa respondeu
    [ "$rc" -eq 0 ] || [ "$rc" -eq 14 ]
}
if /opt/gato-nvidia/nvidia-installer --silent --dkms --install-compat32-libs \
      --compat32-libdir=lib/i386-linux-gnu \
      --glvnd-egl-config-path=/usr/share/glvnd/egl_vendor.d \
      && modprobe nvidia-drm && placa_ok; then
    mkdir -p /etc/X11/xorg.conf.d
    cat > /etc/X11/xorg.conf.d/20-gato-nvidia.conf <<'C'
Section "Device"
    Identifier "Quadro K420"
    Driver "nvidia"
EndSection
C
    # Impede o Xorg de registrar a mesma placa duas vezes (cursor piscando)
    cat > /etc/X11/xorg.conf.d/10-sem-gpu-duplicada.conf <<'C'
Section "ServerFlags"
    Option "AutoAddGPU" "false"
EndSection
C
    # Não apaga o cache de shaders: programas 3D abrem com menos engasgos
    echo '__GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1' > /etc/environment.d/60-gato-nvidia.conf
    # Mantém a placa em desempenho máximo
    cat > /etc/xdg/autostart/gato-nvidia.desktop <<'C'
[Desktop Entry]
Type=Application
Name=Gato OS - desempenho NVIDIA
Exec=nvidia-settings -a [gpu:0]/GpuPowerMizerMode=1
NoDisplay=true
C
    rm -rf /opt/gato-nvidia
    exit 0
fi
echo "Falhou: voltando ao nouveau. Detalhes em /var/log/nvidia-installer.log"
/usr/local/sbin/gato-nvidia-desfazer
systemctl --no-block reboot
exit 1
X
chmod 755 /usr/local/sbin/gato-nvidia-instalar
cat > /etc/systemd/system/gato-nvidia-instalar.service <<'X'
[Unit]
Description=Gato OS - instala o driver NVIDIA 470 (uma vez)
After=local-fs.target systemd-modules-load.service
Before=sddm.service display-manager.service
[Service]
Type=oneshot
ExecStart=/usr/local/sbin/gato-nvidia-instalar
TimeoutStartSec=20min
[Install]
WantedBy=graphical.target
X
systemctl daemon-reload
systemctl enable gato-nvidia-instalar.service

echo "== 4/4 Desativando o nouveau"
cat > /etc/modprobe.d/gato-nvidia.conf <<'X'
blacklist nouveau
options nouveau modeset=0
X
update-initramfs -u -k all

echo
echo "Pronto. Salve seus trabalhos e reinicie."
echo "A próxima inicialização demora alguns minutos. Não desligue."
