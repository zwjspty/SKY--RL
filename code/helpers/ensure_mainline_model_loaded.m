function ensure_mainline_model_loaded(cfg)
%ENSURE_MAINLINE_MODEL_LOADED Load the intended model path and close conflicts.

bdName = cfg.modelName;
targetPath = char(java.io.File(cfg.modelPath).getCanonicalPath());

if bdIsLoaded(bdName)
    loadedPath = get_param(bdName, 'FileName');
    if ~isempty(loadedPath)
        loadedPath = char(java.io.File(loadedPath).getCanonicalPath());
    end

    if ~strcmpi(loadedPath, targetPath)
        close_system(bdName, 0);
    end
end

if ~bdIsLoaded(bdName)
    load_system(cfg.modelPath);
end
end
