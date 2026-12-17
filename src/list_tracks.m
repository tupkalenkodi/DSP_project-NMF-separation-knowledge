% track names of a subset, sorted to fix the order of the songs
% subsets: 'test' (test folder), 'valid' (valid_frac of the train folder,
% drawn with a fixed seed), 'train' (the rest of the train folder)
function names = list_tracks(cfg, subset)
    % validation tracks live in the train folder
    folder = subset;
    if strcmp(subset, 'valid'), folder = 'train'; end
    entries = dir(fullfile(cfg.path.data, folder));

    % song folders only (needed to omit e.g. .DS_Store in my case)
    is_song = [entries.isdir] & ~startsWith({entries.name}, '.');
    names = sort({entries(is_song).name});

    if strcmp(subset, 'test'), return, end

    % fixed seed: the split is the same in every call
    rng(cfg.seed)
    n = numel(names);
    is_valid = false(1, n);
    is_valid(randperm(n, cfg.data.valid_frac * n)) = true;

    if strcmp(subset, 'valid')
        names = names(is_valid);
    else
        names = names(~is_valid);
    end
end
