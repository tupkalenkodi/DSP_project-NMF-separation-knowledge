clear; clc; close all
set(groot, 'defaultAxesFontSize', 8)

root = fileparts(mfilename('fullpath'));
cfg = config();
betas = cfg.betas;
names = {'Oracle', 'Supervised', 'Semi-supervised', 'VIMM', 'VUIMM'};
titles = {'vocals SI-SDR', 'vocals SI-SIR', 'vocals SI-SAR', 'accompaniment SI-SDR'};
source = [1 1 1 2];
metric = [1 2 3 1];

load(fullfile(root, 'results_it50', 's0_test.mat'), 'res0')
irm = median(res0.upper_bound, 3);
mix = median(res0.lower_bound, 3);

scores = load_scores(fullfile(root, 'results_it50'));
[n_betas, ~, ~, n_tracks, n_methods] = size(scores);


[b, ~, m] = ndgrid(1 : n_betas, 1 : n_tracks, 1 : n_methods);
beta = betas(b);

%% fig 2
figure('Units', 'centimeters', 'Position', [2 2 18 10], 'Visible', 'off')
tiledlayout(2, 2, 'TileSpacing', 'compact', 'Padding', 'tight')
colororder(["#0072B2", "#D55E00", "#009E73", "#882255"])
for k = 1 : 4
    nexttile
    y = scores(:, source(k), metric(k), :, :);
    y(isinf(y)) = NaN;
    boxchart(m(:), y(:), 'GroupByColor', beta(:), 'MarkerStyle', '.', 'BoxFaceAlpha', 0.5)
    hold on
    yline(irm(source(k), metric(k)), '--')
    if metric(k) ~= 3
        yline(mix(source(k), metric(k)), ':', 'LineWidth', 1.5)
    end
    xticks(1 : n_methods)
    xticklabels({'Oracle', 'Sup.', 'Semi-sup.', 'VIMM', 'VUIMM'})
    if k <= 2, xticklabels([]), end
    if mod(k, 2), ylabel('dB'), end
    title(titles{k}, 'FontWeight', 'normal')
end
lgd = legend(["\beta = " + betas, "IRM", "mixture"], 'Orientation', 'horizontal');
lgd.Layout.Tile = 'north';

fig_dir = fullfile(root, 'figures');
if ~isfolder(fig_dir), mkdir(fig_dir), end
drawnow
exportgraphics(gcf, fullfile(fig_dir, 'fig2_scores.pdf'), 'ContentType', 'vector')
fprintf('silent estimates (rows: beta, columns: method):\n')
disp(squeeze(sum(any(isinf(scores), [2 3]), 4)))

%% table 4
med = median(scores, 4);
cols = zeros(n_betas, 4, n_methods);
for k = 1 : 4
    cols(:, k, :) = med(:, source(k), metric(k), 1, :);
end
print_rows(names, betas, cols)
fprintf('IRM & -- & %.1f & %.1f & %.1f & %.1f \\\\\n', irm(1, 1), irm(1, 2), irm(1, 3), irm(2, 1));
fprintf('Mixture & -- & %.1f & %.1f & -- & %.1f \\\\\n', mix(1, 1), mix(1, 2), mix(2, 1));

%% table 5
caps = [50 100 200];
med_it = zeros(n_betas, numel(caps), n_methods);
for c = 1 : numel(caps)
    s = load_scores(fullfile(root, sprintf('results_it%d', caps(c))));
    med_it(:, c, :) = median(s(:, 1, 1, :, :), 4);
end
print_rows(names, betas, med_it)


function scores = load_scores(res_dir)
    load(fullfile(res_dir, 's1_test.mat'), 'res1')
    load(fullfile(res_dir, 's2_test.mat'), 'res2')
    load(fullfile(res_dir, 's3_test.mat'), 'res3')
    scores = cat(5, res1.nmf, res2.sup, res2.semi, res3.vimm, res3.vuimm);
end

function print_rows(names, betas, X)
    for m = 1 : numel(names)
        for b = 1 : numel(betas)
            if b == 1, fprintf('%s', names{m}); end
            fprintf(' & %g', betas(b));
            fprintf(' & %.1f', X(b, :, m));
            fprintf(' \\\\\n');
        end
    end
end
