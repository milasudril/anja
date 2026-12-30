#@	{
#@	"targets":
#@		[{
#@		"name":"mainwindowstart.png","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"rm","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		},{
#@		"name":"waveformloaded.png","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"rm","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		},{
#@		"name":"mixerfull.png","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"rm","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		},{
#@		"name":"sessfull.png","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		},{
#@		"name":"portselector.png","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"rm","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		},{
#@		"name":"anja_layout.txt","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"rm","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		},{
#@		"name":"anja_jackports.txt","dependencies":
#@			[{"ref":"xvfb-run","rel":"tool"}
#@			,{"ref":"import","rel":"tool"}
#@			,{"ref":"xdotool","rel":"tool"}
#@			,{"ref":"jackd","rel":"tool"}
#@			,{"ref":"jack_wait","rel":"tool"}
#@			,{"ref":"../anja","rel":"misc"}
#@			,{"ref":"rmdir","rel":"tool"}
#@			,{"ref":"rm","rel":"tool"}
#@			,{"ref":"sleep","rel":"tool"}]
#@		}]
#@	}

set -eo pipefail

# Restart the script within an xvfb session
if [ -z "$IN_XVFB" ]; then
        export IN_XVFB=1
        exec xvfb-run -a -s "-screen 0 1366x768x24" bash "$0" "$@"
fi

jack_init()
        {
        if echo "shmtest" > /dev/shm/anja_build_shmtest; then
                rm /dev/shm/anja_build_shmtest
        else
                >&2 echo "Error: Failed to use shared memory"
                return 1
        fi
        export JACK_NO_AUDIO_RESERVATION=1
        export JACK_DEFAULT_SERVER=dummy
        jackd --no-mlock -p 64 --no-realtime -d dummy -p 4096 &
        jack=$!
        >&2 echo "Waiting for JACK"
        timeout 30 jack_wait -w
        return 0
        }

jack_kill()
        {
        kill $jack 2>/dev/null
        }

fifo_init()
        {
        tmpdir=$(mktemp -d)
        mkfifo "$tmpdir/anja_fifo"
        }

fifo_kill()
        {
        rm -rf "$tmpdir" 2>/dev/null
        }

anja_kill()
        {
        kill $anja 2>/dev/null
        }

cleanup()
        {
        set +e
        anja_kill
        fifo_kill
        jack_kill
        }

anja_wait()
        {
        for i in $(seq 1 10); do
                sleep 1
                if ! jack_lsp | grep anja >/dev/null 2>&1; then
                        >&2 echo "Waiting for Anja"
                else
                        return 0
                fi
        done
        >&2 echo "No Anja ports in JACK. Killed?"
        return 1
        }

target_dir=$1
in_dir=$2

trap 'cleanup;exit -1' EXIT INT TERM HUP

jack_init
fifo_init

"$target_dir"/anja --theme=light --script="$tmpdir/anja_fifo" > "$target_dir"/"$in_dir"/anja_layout.txt &
anja=$!
anja_wait
>&2 echo "Anja is alive"

jack_lsp | grep '\.anja' > "$target_dir"/"$in_dir"/anja_jackports.txt
anjawin=$(xdotool search --all --onlyvisible --pid $anja)

import -window $anjawin "$target_dir"/"$in_dir"/mainwindowstart.png
exec 3>"$tmpdir/anja_fifo"
echo "layout inspect" >&3
echo "port selector open,18" >&3
sleep 1
anjawin=$(xdotool search --all --name "Master out: Port selection")
import -window $anjawin "$target_dir"/"$in_dir"/portselector.png
echo "port selector close" >&3
echo "waveform load,0,testbank/alien_scanner.wav" >&3
sleep 5
anjawin=$(xdotool search --all --onlyvisible --pid $anja)
import -window $anjawin "$target_dir"/"$in_dir"/waveformloaded.png
echo "settings,channels" >&3
sleep 1
import -window $anjawin "$target_dir"/"$in_dir"/mixerfull.png
echo "settings,session" >&3
sleep 1
import -window $anjawin "$target_dir"/"$in_dir"/sessfull.png
echo "exit" >&3
exec 3<&-
wait $anja
cleanup
trap : 0
