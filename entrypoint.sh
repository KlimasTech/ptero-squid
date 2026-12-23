#!/bin/bash
# Squid - maly serwer Linux (Alpine/Debian) dostepny przez SSH, dla Pterodactyla.
# Wings startuje kontener jako uid 988 z rootfs tylko do odczytu, wiec sshd dziala bez roota:
# klucz hosta, authorized_keys i konfiguracja leza w /home/container/.ssh, logowanie wylacznie kluczem.
SSH_PORT="${SERVER_PORT:-2222}"
PUBLIC_HOST="${PUBLIC_HOST:-<adres-serwera>}"
SSH_DIR=/home/container/.ssh
mkdir -p "$SSH_DIR" /home/container/logs
chmod 700 "$SSH_DIR"

[ -f "$SSH_DIR/ssh_host_ed25519_key" ] || ssh-keygen -q -t ed25519 -N '' -f "$SSH_DIR/ssh_host_ed25519_key"

KEY_NOTE=""
if [ -n "${SSH_PUBLIC_KEY:-}" ]; then
  printf '%s\n' "$SSH_PUBLIC_KEY" > "$SSH_DIR/authorized_keys"
else
  # brak klucza w ustawieniach: wygeneruj parę kluczy do pobrania z Menedżera plików
  if [ ! -f /home/container/squid_key ]; then
    ssh-keygen -q -t ed25519 -N '' -C squid-generated -f /home/container/squid_key
    cat /home/container/squid_key.pub > "$SSH_DIR/authorized_keys"
    KEY_NOTE="Wygenerowano klucz: pobierz plik squid_key z Menedżera plików (potem go usuń), ssh -i squid_key"
  fi
fi
chmod 600 "$SSH_DIR/authorized_keys" 2>/dev/null

cat > "$SSH_DIR/environment" <<SSHENV
PATH=/home/container/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
SSHENV
cat > "$SSH_DIR/sshd_config" <<SSHCFG
Port ${SSH_PORT}
ListenAddress 0.0.0.0
HostKey $SSH_DIR/ssh_host_ed25519_key
PidFile $SSH_DIR/sshd.pid
AuthorizedKeysFile $SSH_DIR/authorized_keys
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
UsePAM no
StrictModes no
PermitRootLogin no
PermitUserEnvironment yes
PrintMotd no
ClientAliveInterval 60
Subsystem sftp internal-sftp
SSHCFG
[ -f /home/container/.bashrc ] || cp /etc/skel/.bashrc /home/container/.bashrc 2>/dev/null
[ -f /home/container/.profile ] || printf '%s\n' '[ -n "$BASH_VERSION" ] && [ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"' > /home/container/.profile

SSHD_BIN="$(command -v sshd || echo /usr/sbin/sshd)"
"$SSHD_BIN" -f "$SSH_DIR/sshd_config" -E /home/container/logs/sshd.log
sleep 1
SSHD_PID="$(cat "$SSH_DIR/sshd.pid" 2>/dev/null)"
if [ -z "$SSHD_PID" ] || ! kill -0 "$SSHD_PID" 2>/dev/null; then
  echo "[SQUID] BLAD: sshd nie wystartowal:"; tail -n 20 /home/container/logs/sshd.log; exit 1
fi

cleanup() { echo "[SQUID] zatrzymywanie..."; kill "$SSHD_PID" 2>/dev/null; exit 0; }
trap cleanup INT TERM

echo "========================================================"
echo "SQUID READY"
echo "  System: $(. /etc/os-release; echo "$PRETTY_NAME")"
echo "  SSH:    ssh -p ${SSH_PORT} container@${PUBLIC_HOST}   (logowanie kluczem)"
[ -n "$KEY_NOTE" ] && echo "  $KEY_NOTE"
echo "  Dane trwale: /home/container (reszta systemu jest tylko do odczytu)"
echo "========================================================"
echo "[SQUID] Konsola: wpisz polecenie powłoki, wynik pojawi się tutaj."

while true; do
  kill -0 "$SSHD_PID" 2>/dev/null || { echo "[SQUID] sshd zakonczyl dzialanie"; exit 1; }
  if IFS= read -r -t 2 line; then
    line="${line%$'\r'}"
    case "$line" in
      "") ;;
      exit|stop|quit) cleanup ;;
      *) (cd /home/container && timeout 120 bash -c "$line" 2>&1) ;;
    esac
  fi
done
