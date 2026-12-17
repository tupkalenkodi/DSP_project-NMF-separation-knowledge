% computes metrics
function m = eval_track(tr, est)
    refs = [tr.vocals tr.accomp]; % true sources, n x 2

    m = zeros(2, 3);
    for j = 1 : 2
        m(j, :) = si_metrics(est(:, j), refs, j);
    end
end


function d = si_metrics(e, refs, j)
    s = refs(:, j); % the true source this estimate should match

    % silent: it contains nothing of the true source -- skip then
    if all(e == 0)
        d = [-Inf -Inf -Inf];
        return
    end

    % target
    alpha = (s' * e) / (s' * s);
    target = alpha * s;

    % projection
    c = refs \ e; % least squares
    explained = refs * c;

    % interference + artifacts
    interf = explained - target; % the other source leaking into e
    artif = e - explained; % what no true source can explain

    % energies
    E_target = sum(target .^ 2);
    E_interf = sum(interf .^ 2);
    E_artif = sum(artif .^ 2);

    % metrics themself
    sdr = 10 * log10(E_target / (E_interf + E_artif));
    sir = 10 * log10(E_target / E_interf);
    sar = 10 * log10(E_target / E_artif);
    d = [sdr sir sar];
end
