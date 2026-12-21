#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="igorlinux"
iso_label="IGOR_1_3"
iso_publisher="Igor Linux <https://igor.gibranlp.dev>"
iso_application="Igor Linux Installer and Recovery"
iso_version="1.3"
if [[ -n ${SPECTRUM_ISO_REVISION:-} ]]; then
    [[ $SPECTRUM_ISO_REVISION =~ ^[1-9][0-9]*$ ]] || { printf 'Invalid ISO revision\n' >&2; exit 1; }
    iso_version+="-r$SPECTRUM_ISO_REVISION"
    iso_label+="_R$SPECTRUM_ISO_REVISION"
fi
install_dir="igorlinux"
buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
iso_build_jobs=${SPECTRUM_ISO_JOBS:-2}
[[ $iso_build_jobs =~ ^[1-9][0-9]*$ ]] && ((iso_build_jobs <= 16)) || { printf 'SPECTRUM_ISO_JOBS must be 1–16.\n' >&2; exit 2; }
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M' '-processors' "$iso_build_jobs" '-mem' '512M')
bootstrap_tarball_compression=('zstd' '-c' "-T$iso_build_jobs" '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/root/.automated_script.sh"]="0:0:755"
  ["/usr/local/bin/spectrum-hardware-report"]="0:0:755"
  ["/usr/local/bin/spectrum-snapshot"]="0:0:755"
  ["/usr/local/bin/spectrum"]="0:0:755"
  ["/usr/local/bin/spectrum-installer"]="0:0:755"
  ["/usr/local/bin/spectrum-recovery"]="0:0:755"
  ["/usr/local/bin/spectrum-rescue-shell"]="0:0:755"
  ["/usr/local/bin/spectrum-live-welcome"]="0:0:755"
  ["/usr/local/bin/spectrum-live-session"]="0:0:755"
  ["/usr/local/bin/spectrum-live-network"]="0:0:755"
  ["/usr/local/lib/spectrumos/network-adapter"]="0:0:755"
  ["/usr/local/lib/spectrumos/spectrum-installer-backend"]="0:0:755"
  ["/usr/local/lib/spectrumos/spectrum-installer-storage"]="0:0:755"
  ["/usr/local/share/spectrumos/source/install.sh"]="0:0:755"
  ["/usr/local/share/spectrumos/source/scripts/check-lean-package"]="0:0:755"
  ["/usr/local/share/spectrumos/source/vendor/paru"]="0:0:755"
  ["/root/.gnupg"]="0:0:700"
  ["/usr/local/bin/choose-mirror"]="0:0:755"
  ["/usr/local/bin/Installation_guide"]="0:0:755"
  ["/usr/local/bin/livecd-sound"]="0:0:755"
)
