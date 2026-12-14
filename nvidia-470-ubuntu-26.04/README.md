# NVIDIA 470.256.02 para Ubuntu 26.04 (kernel 7)

Driver NVIDIA 470.256.02 adaptado para versões recentes do Ubuntu, com
instalação automática feita para o Gato OS.

Testado somente no Gato OS (base Ubuntu 26.04), com uma Quadro K420,
kernel 7.0.0-48-generic e KDE Plasma em X11. Não foi testado no Ubuntu puro.

## Instalar
1. Instale as dependências:
   `sudo apt install build-essential dkms linux-headers-$(uname -r)`
2. Baixe `gato-nvidia-470.256.02.tar.xz` e `SHA256SUMS` em Releases.
3. Confira e extraia:
   `sha256sum -c SHA256SUMS && tar xf gato-nvidia-470.256.02.tar.xz`
4. Salve seus trabalhos e rode:
   `cd gato-nvidia-470.256.02 && sudo bash instalar-nvidia.sh`
5. Reinicie. A primeira inicialização demora alguns minutos; não desligue.

## Desfazer
`sudo gato-nvidia-desfazer` e reinicie. O sistema volta ao nouveau.

## Avisos
- O driver 470 não recebe mais atualizações da NVIDIA, nem de segurança.
- Um dos patches desliga a verificação objtool na parte fechada do driver.
- Uma atualização do kernel pode impedir o driver de compilar.
- Wayland não foi testado.
- O instalador desliga o `AutoAddGPU` do Xorg, para a placa não ser registrada
  duas vezes (isso fazia o cursor piscar). Em computadores com duas placas de
  vídeo, a segunda pode não ser usada. Não foi testado nesse caso.

## Créditos
- Driver: NVIDIA Corporation, sob a licença dela (arquivo `LICENSE` dentro da
  pasta do driver). Os arquivos binários não foram modificados.
- Patches para kernels novos: joanbm,
  https://github.com/joanbm/nvidia-470xx-linux-mainline (commit 825e3cf).
- Instalação automática e integração: Gato OS.

Projeto não oficial, sem vínculo com a NVIDIA e sem garantia.
