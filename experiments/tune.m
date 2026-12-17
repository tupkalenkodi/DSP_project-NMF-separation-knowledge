function cfg = tune(cfg)
    for b = 1 : numel(cfg.betas)
        % working copy
        c = cfg;
        c.data.eval_subset = 'valid';
        c.print_tracks = false;
        c.betas = cfg.betas(b);
        c.tuned = cfg.tuned(b);

        [c, scores(b).s2.K] = search_s2(c, 'K');
        [c, scores(b).s2.n_train] = search_s2(c, 'n_train');
        [c, scores(b).s3.R] = search_s3(c, 'R');
        [c, scores(b).s3.viterbi_penalty] = search_s3(c, 'viterbi_penalty');

        cfg.tuned(b) = c.tuned;

        tuned = cfg.tuned(1 : b);
        save(fullfile(cfg.path.res, 'tuning.mat'), 'tuned', 'scores');
    end
end


% S2
function [cfg, score] = search_s2(cfg, name)
    values = cfg.tune.s2.(name);
    score = zeros(2, numel(values)); % rows: sup, semi

    for v = 1 : numel(values)
        % both methods try the same value
        cfg.tuned.sup.(name) = values(v);
        cfg.tuned.semi.(name) = values(v);
        res = s2(cfg);

        % median vocals SDR over the tracks
        score(1, v) = median(res.sup(1, 1, 1, :));
        score(2, v) = median(res.semi(1, 1, 1, :));

        fprintf('beta = %-3g  %-15s = %-4g  SDR SUP  %5.2f | SEMI  %5.2f\n', ...
            cfg.betas, name, values(v), score(1, v), score(2, v));
    end

    % each method keeps its own best value
    [~, best] = max(score(1, :));
    cfg.tuned.sup.(name) = values(best);
    [~, best] = max(score(2, :));
    cfg.tuned.semi.(name) = values(best);
end


% S3
function [cfg, score] = search_s3(cfg, name)
    values = cfg.tune.s3.(name);
    score = zeros(2, numel(values)); % rows: vimm, vuimm

    for v = 1 : numel(values)
        cfg.tuned.vimm.(name) = values(v);
        cfg.tuned.vuimm.(name) = values(v);
        res = s3(cfg);

        score(1, v) = median(res.vimm(1, 1, 1, :));
        score(2, v) = median(res.vuimm(1, 1, 1, :));

        fprintf('beta = %-3g  %-15s = %-4g  SDR VIMM %5.2f | VUIMM %5.2f\n', ...
            cfg.betas, name, values(v), score(1, v), score(2, v));
    end

    [~, best] = max(score(1, :));
    cfg.tuned.vimm.(name) = values(best);
    [~, best] = max(score(2, :));
    cfg.tuned.vuimm.(name) = values(best);
end
