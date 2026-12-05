function usejava --description 'Cambia el JDK activo en esta terminal: usejava 17|21|25'
    set -l dir $HOME/.local/share/java/jdk-$argv[1]
    if not test -x $dir/bin/java
        echo "No existe el JDK '$argv[1]'. Disponibles:" (path basename $HOME/.local/share/java/jdk-* | string match -rg '^jdk-(\d+)$')
        return 1
    end
    # quitar el bin del JDK anterior del PATH y poner el nuevo
    set -gx PATH (string match -v -- "$JAVA_HOME/bin" $PATH)
    set -gx JAVA_HOME $dir
    set -gx PATH $JAVA_HOME/bin $PATH
    java -version 2>&1 | head -1
end
