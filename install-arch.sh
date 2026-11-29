#!/usr/bin/env bash

set -euo pipefail

# Particionamento

DISK=/dev/nvme0n1

wipefs -af "$DISK"

sfdisk --wipe always --wipe-partitions always --lock "$DISK" <<EOF

label: gpt

size=1GiB, type=U, name="EFI"
size=16GiB, type=S, name="swap"
size=50GiB, type=L, name="root"
size=+, type=H, name="home"

EOF

# Espera de Seguranca

udevadm settle

# Formatacao

mkfs.fat -F32 "${DISK}p1"
mkswap "${DISK}p2"
mkfs.ext4 "${DISK}p3"
mkfs.ext4 "${DISK}p4"

# Montagem

mount "${DISK}p3" /mnt
mount --mkdir "${DISK}p1" /mnt/boot
mount --mkdir "${DISK}p4" /mnt/home
swapon "${DISK}p2"

# Instalacao 

pacstrap -K /mnt base linux linux-firmware amd-ucode dosfstools git networkmanager nano sudo base-devel firefox kitty fastfetch grub efibootmgr

# genfstab & chroot & Nome de Usuario

genfstab -U /mnt >> /mnt/etc/fstab

USERNAME=gyro

arch-chroot /mnt /bin/bash -s -- "$USERNAME"  <<'EOF'

USERNAME=$1

# Host e Usuario

useradd -m -G wheel -s /bin/bash "$USERNAME"

echo "%wheel ALL=(ALL:ALL) ALL" > /etc/sudoers.d/10-wheel

chmod 440 /etc/sudoers.d/10-wheel

echo "archlinux" > /etc/hostname

# Relogio

ln -sf /usr/share/zoneinfo/America/Sao_Paulo /etc/localtime

hwclock --systohc

# Locale

sed -i 's/^#pt_BR.UTF-8 UTF-8/pt_BR.UTF-8 UTF-8/' /etc/locale.gen

locale-gen

echo "LANG=pt_BR.UTF-8" > /etc/locale.conf

# Teclado

echo "KEYMAP=br-abnt2" > /etc/vconsole.conf

# Rede

systemctl enable NetworkManager

# GRUB 

grub-install --target=x86_64-efi --efi-directory=/boot --bootloader-id=GRUB

grub-mkconfig -o /boot/grub/grub.cfg

EOF

# Senhas (Fora do heredoc)

arch-chroot /mnt passwd "$USERNAME"

arch-chroot /mnt passwd
