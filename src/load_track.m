% loads the slice of one track, downmixed from stereo to mono
% slice: the slice_len seconds with the most vocal energy
function tr = load_track(cfg, subset, name)
    % validation tracks live in the train folder
    folder = subset;
    if strcmp(subset, 'valid'), folder = 'train'; end
    song = fullfile(cfg.path.data, folder, name);

    fs = cfg.data.fs;
    slice_len = cfg.data.slice_len;

    % vocal energy of each second
    vocals = mean(audioread(fullfile(song, 'vocals.wav')), 2);
    n_sec = floor(numel(vocals) / fs);
    energy = sum(reshape(vocals(1 : n_sec * fs) .^ 2, fs, n_sec), 1);

    % energy of each window of slice_len seconds -> find the loudest one
    [~, k] = max(movsum(energy, [0, slice_len - 1], 'Endpoints', 'discard'));
    slice = (k - 1) * fs + [1, slice_len * fs]; % first and last sample

    stems = {'vocals', 'drums', 'bass', 'other'};
    for i = 1 : numel(stems)
        x = audioread(fullfile(song, [stems{i} '.wav']), slice);

        % stereo to mono conversion
        tr.(stems{i}) = mean(x, 2);
    end

    tr.name = name;
    tr.accomp = tr.drums + tr.bass + tr.other;

    % the mixture file differs from the sum of the stems (rounding),
    % so the mixture is defined as the sum
    tr.mix = tr.vocals + tr.accomp;
end
