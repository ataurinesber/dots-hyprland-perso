function mkcd --description 'Crée un dossier et entre dedans'
    mkdir -p $argv[1]; and cd $argv[1]
end
