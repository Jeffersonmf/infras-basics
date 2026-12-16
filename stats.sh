#!/usr/bin/env bash
# Painel fixo com o estado, a CPU e a memória de todas as infras.
#   ./stats.sh          painel ao vivo (teclas: m, c, n para ordenar, q para sair)
#   ./stats.sh --once   mostra uma vez e sai (também é o modo usado fora de um terminal)
# Funciona com o bash 3.2 e o awk que já vêm no macOS.
set -u
cd "$(dirname "$0")" || exit 1

ONCE=0
[ "${1:-}" = "--once" ] && ONCE=1
[ -t 0 ] && [ -t 1 ] || ONCE=1

VM=$(docker info --format '{{.NCPU}} {{.MemTotal}}' 2>/dev/null) || {
	printf '\033[31mO Docker não está rodando.\033[0m Ligue com: \033[36mmake docker\033[0m\n'
	exit 1
}
NCPU=${VM% *}
MEMTOTAL=${VM#* }

# Cada pasta com um Makefile é uma infra
ALL=""
for d in */Makefile; do ALL="$ALL ${d%/Makefile}"; done

TMP=$(mktemp -d "${TMPDIR:-/tmp}/infras-stats.XXXXXX") || exit 1
COLLECTOR=""
SORT=mem

cleanup() {
	trap - EXIT INT TERM HUP
	[ -n "$COLLECTOR" ] && kill "$COLLECTOR" 2>/dev/null && wait "$COLLECTOR" 2>/dev/null
	[ "$ONCE" = 1 ] || printf '\033[?25h\033[?1049l'
	rm -f "$TMP/ps" "$TMP/ps.new" "$TMP/stats" "$TMP/stats.new" "$TMP/argocd" "$TMP/down"
	rmdir "$TMP" 2>/dev/null
	exit 0
}
trap cleanup EXIT INT TERM HUP

collect() {
	if ! docker ps -a --filter name=^infra- --format '{{.Names}}|{{.State}}|{{.Status}}' >"$TMP/ps.new" 2>/dev/null; then
		: >"$TMP/down"
		return
	fi
	docker stats --no-stream --format '{{.Name}}|{{.CPUPerc}}|{{.MemUsage}}' >"$TMP/stats.new" 2>/dev/null
	mv "$TMP/ps.new" "$TMP/ps"
	mv "$TMP/stats.new" "$TMP/stats"
	rm -f "$TMP/down"
}

# O Argo CD não é um container: são pods dentro do K3s
collect_argocd() {
	docker exec infra-k3s kubectl -n argocd get pods --no-headers 2>/dev/null |
		awk '{ split($2, r, "/"); t++; if ($3 == "Running" && r[1] == r[2]) ok++ } END { if (t) print ok + 0 "/" t }' >"$TMP/argocd"
}

render() {
	awk -F'|' -v sortby="$SORT" -v ncpu="$NCPU" -v memtotal="$MEMTOTAL" -v all="$ALL" \
		-v lines="$1" -v now="$(date +%H:%M:%S)" -v once="$ONCE" -v argofile="$TMP/argocd" '
	function mb(s,  v) {
		v = s + 0
		if (s ~ /GiB/) return v * 1024
		if (s ~ /MiB/) return v
		if (s ~ /KiB/) return v / 1024
		return 0
	}
	function human(m) { return m >= 1024 ? sprintf("%.1f GB", m / 1024) : sprintf("%.0f MB", m) }
	function level(p) { return p >= 90 ? RED : p >= 70 ? YELLOW : GREEN }
	function bar(p, w, color,  i, f, s) {
		f = int(p * w / 100 + 0.5); if (f > w) f = w; if (p > 0.5 && f < 1) f = 1
		s = color; for (i = 1; i <= f; i++) s = s "█"
		s = s DIM; for (; i <= w; i++) s = s "░"
		return s OFF
	}
	function uptime(s) {
		sub(/^Up /, "", s); sub(/ \(.*/, "", s)
		if (s ~ /Less than/) return "0s"
		if (s ~ /About a minute/) return "1min"
		if (s ~ /About an hour/) return "1h"
		sub(/ seconds?/, "s", s); sub(/ minutes?/, "min", s); sub(/ hours?/, "h", s)
		sub(/ days?/, "d", s); sub(/ weeks?/, "sem", s); sub(/ months?/, "mes", s)
		return s
	}
	function before(a, b) {
		if (on[a] != on[b]) return on[a] > on[b]
		if (sortby == "cpu" && cpu[a] != cpu[b]) return cpu[a] > cpu[b]
		if (sortby == "mem" && mem[a] != mem[b]) return mem[a] > mem[b]
		return name[a] < name[b]
	}
	BEGIN {
		B = "\033[1m"; DIM = "\033[2m"; RED = "\033[31m"; GREEN = "\033[32m"; YELLOW = "\033[33m"; CYAN = "\033[36m"; OFF = "\033[0m"
		getline argo < argofile
	}
	FILENAME ~ /\/ps$/ {
		n++; id = $1; sub(/^infra-/, "", id); name[n] = id; idx[$1] = n; seen[id] = 1
		on[n] = ($2 == "running")
		if ($3 ~ /\(unhealthy\)/)           { st[n] = "falhou";    sc[n] = RED }
		else if ($3 ~ /health: starting/)   { st[n] = "subindo";   sc[n] = YELLOW }
		else if ($2 == "running")           { st[n] = "ok";        sc[n] = GREEN; good++ }
		else if ($2 == "restarting")        { st[n] = "reinicia";  sc[n] = RED }
		else                                { st[n] = "parado";    sc[n] = DIM }
		up[n] = on[n] ? uptime($3) : ""
		next
	}
	($1 in idx) {
		i = idx[$1]; cpu[i] = $2 + 0; split($3, u, " / "); mem[i] = mb(u[1])
		tcpu += cpu[i]; tmem += mem[i]; if (mem[i] > top) top = mem[i]
	}
	END {
		for (i = 1; i <= n; i++) ord[i] = i
		for (i = 2; i <= n; i++) {
			k = ord[i]
			for (j = i - 1; j >= 1 && before(k, ord[j]); j--) ord[j + 1] = ord[j]
			ord[j + 1] = k
		}
		vm = memtotal / 1048576; pc = ncpu ? tcpu / ncpu : 0; pm = vm ? tmem * 100 / vm : 0

		out[++o] = sprintf("%sINFRAS%s   %s%d ok%s de %d containers   %s%s%s", B, OFF, GREEN, good, OFF, n, DIM, now, OFF)
		out[++o] = ""
		out[++o] = sprintf("  CPU      %s  %3.0f%%  de %d nucleos", bar(pc, 30, level(pc)), pc, ncpu)
		out[++o] = sprintf("  Memoria  %s  %3.0f%%  %s de %s", bar(pm, 30, level(pm)), pm, human(tmem), human(vm))
		out[++o] = ""
		out[++o] = sprintf("%s  %-22s %-9s %7s  %-10s %8s  %-10s %7s%s", DIM, "INFRA", "ESTADO", "CPU", "", "MEMORIA", "", "NO AR", OFF)

		room = once ? n : lines - o - 4
		for (i = 1; i <= n && i <= room; i++) {
			k = ord[i]
			if (on[k])
				out[++o] = sprintf("  %-22s %s%-9s%s %6.1f%%  %s %8s  %s %7s", name[k], sc[k], st[k], OFF, cpu[k], bar(cpu[k], 10, level(cpu[k])), human(mem[k]), bar(top ? mem[k] * 100 / top : 0, 10, CYAN), up[k])
			else
				out[++o] = sprintf("%s  %-22s %-9s%s", DIM, name[k], st[k], OFF)
		}
		if (n > room && room >= 0) out[++o] = sprintf("%s  ... e mais %d (aumente a janela)%s", DIM, n - room, OFF)

		m = split(all, a, " ")
		for (i = 1; i <= m; i++) if (a[i] != "argocd" && !(a[i] in seen)) off = off " " a[i]
		line = argo != "" ? "  Argo CD: " argo " pods prontos (dentro do k3s)" : "  Argo CD: desligado"
		if (off != "") line = line "   " DIM "Desligadas:" off OFF
		out[++o] = line
		if (!once) out[++o] = sprintf("%s  ordenar: [m]emoria [c]pu [n]ome   [q] sair%s", DIM, OFF)

		for (i = 1; i <= o; i++) printf "%s%s\n", out[i], once ? "" : "\033[K"
	}' "$TMP/ps" "$TMP/stats"
}

if [ "$ONCE" = 1 ]; then
	collect
	collect_argocd
	[ -f "$TMP/ps" ] && render 0
	exit 0
fi

# A coleta roda à parte (o docker leva uns 2s por medição), para a tela responder na hora
(
	trap - EXIT INT TERM HUP
	round=0
	while kill -0 $$ 2>/dev/null; do
		[ $((round % 5)) = 0 ] && collect_argocd
		collect
		round=$((round + 1))
		sleep 1
	done
) &
COLLECTOR=$!

printf '\033[?1049h\033[?25l\033[HMedindo...'
while :; do
	if [ -f "$TMP/down" ]; then
		printf '\033[H\033[31mO Docker parou de responder.\033[0m Tentando de novo...\033[K\n\033[J'
	elif [ -f "$TMP/stats" ]; then
		size=$(stty size 2>/dev/null)
		frame=$(render "${size%% *}")
		printf '\033[H%s\033[J' "$frame"
	fi
	key=""
	IFS= read -rsn1 -t 1 key
	case "$key" in
		m) SORT=mem ;;
		c) SORT=cpu ;;
		n) SORT=name ;;
		q) exit 0 ;;
	esac
done
