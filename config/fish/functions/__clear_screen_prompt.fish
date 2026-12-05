function __clear_screen_prompt --description 'Ctrl+L sin línea en blanco arriba del prompt'
    set -e __prompt_shown
    commandline -f clear-screen
end
