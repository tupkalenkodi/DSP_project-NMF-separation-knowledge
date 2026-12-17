% S0: bounds
% upper bound: oracle IRM, masks from the true sources
% lower bound: the mixture itself as the estimate of both sources
function res = s0(cfg)
    names = list_tracks(cfg, cfg.data.eval_subset);
    n_tracks = min(cfg.data.n_tracks, numel(names));

    res.name = names(1 : n_tracks);
    res.upper_bound = zeros(2, 3, n_tracks); % [vocals accomp] x [SDR SIR SAR] x track
    res.lower_bound = zeros(2, 3, n_tracks); 

    for i = 1 : n_tracks
        tr = load_track(cfg, cfg.data.eval_subset, names{i});
        n = numel(tr.mix);

        X = stft_spec(cfg, tr.mix);
        V = stft_spec(cfg, tr.vocals);
        A = stft_spec(cfg, tr.accomp);

        est = apply_masks(cfg, X, abs(V) .^ 2, abs(A) .^ 2, n);
        res.upper_bound(:, :, i) = eval_track(tr, est);
        res.lower_bound(:, :, i) = eval_track(tr, [tr.mix tr.mix]);

        if cfg.print_tracks
            fprintf('%3d/%d  %s\n', i, n_tracks, tr.name);
        end
    end
end
