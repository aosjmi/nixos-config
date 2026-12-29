# インストール手順

対象: Ryzen 7 9700X / RTX 5060 Ti / WD_BLACK SN7100 2TB

## 1. USB から起動

ブートメニュー (GIGABYTE は F12) で `UEFI: KIOXIA TransMemory` を選ぶ。
起動しない場合は BIOS で Secure Boot を無効にする。

有線 LAN はそのままつながる。確認:

```sh
ping -c 3 nixos.org
```

## 2. パーティション (SSD の中身はすべて消える)

```sh
sudo -i
lsblk -o NAME,SIZE,MODEL        # SN7100 (約1.8T) のデバイス名を確認。以下 nvme0n1 と仮定

parted /dev/nvme0n1 -- mklabel gpt
parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 1GiB
parted /dev/nvme0n1 -- set 1 esp on
parted /dev/nvme0n1 -- mkpart root ext4 1GiB 100%

mkfs.fat -F 32 -n boot /dev/nvme0n1p1
mkfs.ext4 -L nixos /dev/nvme0n1p2

mount /dev/disk/by-label/nixos /mnt
mount --mkdir -o umask=077 /dev/disk/by-label/boot /mnt/boot
```

## 3. 設定を取ってきてインストール

手順 2 の `sudo -i` で root になっていること。`sudo` を付けて個別に実行すると
`NIX_CONFIG` が引き継がれず、flake が使えないエラーになる。

```sh
export NIX_CONFIG="experimental-features = nix-command flakes"

nixos-generate-config --root /mnt
nix shell nixpkgs#git -c git clone https://github.com/aosjmi/nixos-config /mnt/etc/nixos/config

# この PC 用のハードウェア設定を flake に入れる (git add しないと flake から見えない)
cp /mnt/etc/nixos/hardware-configuration.nix /mnt/etc/nixos/config/
nix shell nixpkgs#git -c git -C /mnt/etc/nixos/config add hardware-configuration.nix

nixos-install --flake '/mnt/etc/nixos/config#desktop'
# 最後に root のパスワードを聞かれる

nixos-enter --root /mnt -c 'passwd neb'
reboot
```

## 4. 初回ログイン後

```sh
# dotfiles を戻す
chezmoi init --apply https://github.com/mcbeeringi/dotfiles.git

# 設定ファイルを自分のものにして、以後はここで編集する
sudo chown -R neb /etc/nixos/config
```

### sway の設定で直す行 (Arch 固有のパス)

```
exec /usr/lib/xfce-polkit/xfce-polkit
  → exec /run/current-system/sw/libexec/polkit-gnome-authentication-agent-1

exec python /usr/share/sway-contrib/inactive-windows-transparency.py --opacity 0.9
  → exec inactive-windows-transparency.py --opacity 0.9
```

`hypridle`, `hyprpaper`, `idlehack`, `batt-notify` は入れていない。必要なら追加するか、行を消す。

## 設定の変更

`configuration.nix` を編集してから:

```sh
sudo nixos-rebuild switch --flake '/etc/nixos/config#desktop'
```

パッケージの更新:

```sh
cd /etc/nixos/config && nix flake update && sudo nixos-rebuild switch --flake '.#desktop'
```

## AI 用に別カーソルを使う (sway の seat)

ydotool の仮想デバイスを別の seat に割り当てると、AI の操作が自分のカーソルを奪わない。

```sh
swaymsg -t get_inputs | grep -i ydotool   # identifier を確認
```

sway の設定に追加:

```
seat ai attach "<確認した identifier>"
```

## 2 つの GPU について

モニターは RTX 5060 Ti につなぐ。sway が内蔵 GPU 側を使って映らない、または重い場合は、
BIOS で内蔵 GPU (IGD) を無効にするのが一番簡単。
