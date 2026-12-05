function fish_right_prompt
    # Duración del último comando, solo si tardó más de 2 segundos
    if test -n "$CMD_DURATION"; and test $CMD_DURATION -gt 2000
        set -l secs (math --scale=1 $CMD_DURATION / 1000)
        set_color 444b6a
        echo -n "$secs""s"
        set_color normal
    end
end
