# ptero-squid

Jajko (egg) Pterodactyla „Squid” z dwoma obrazami do wyboru: mały serwer Linux dostępny przez SSH — **Alpine 3.21** i **Debian 12**. Pomysł wzorowany na darmowej ofercie FROG (Mikrus), ale na własnym panelu Pterodactyl.

- Obrazy: `ghcr.io/klimastech/ptero-squid-alpine`, `ghcr.io/klimastech/ptero-squid-debian` (przebudowywane co poniedziałek).
- Użytkownik `container` (uid 988), SSH na głównej alokacji serwera, logowanie **tylko kluczem**.
- Zmienna `SSH_PUBLIC_KEY`; gdy pusta, przy pierwszym starcie powstaje para kluczy — pobierz `squid_key` z Menedżera plików i usuń go.
- Wings uruchamia kontener bez roota i z systemem plików tylko do odczytu, więc `apt`/`apk` nie działają; trwałe dane to `/home/container`. Wstępnie zainstalowane: bash, git, curl, wget, python3 + pip, tmux, htop, nano, vim, rsync, jq.
- Konsola panelu wykonuje wpisane polecenia powłoki (limit 120 s), `stop` zatrzymuje serwer.

## Użycie

1. Zaimportuj `egg-squid.json` (Admin → Eggs → Import).
2. Utwórz serwer z jedną alokacją (to port SSH). Zalecane limity: 256–512 MB RAM, 3 GB dysku.
3. System wybierasz obrazem Dockera (zakładka Startup). `ssh -p <port> container@<adres>`.

## Licencja

MIT.
