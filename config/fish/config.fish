fish_add_path $HOME/.local/bin

if status is-interactive
    # Commands to run in interactive sessions can go here
end

fish_add_path /home/emanuel/.spicetify

# Java (JDKs Temurin en ~/.local/share/java). Cambiar de versión: usejava 17|21|25
set -gx JAVA_HOME $HOME/.local/share/java/jdk-25
fish_add_path --path --move $JAVA_HOME/bin

# cargo install binaries (ej. spotify-player compilado desde master) con prioridad sobre /usr/bin
fish_add_path $HOME/.cargo/bin
