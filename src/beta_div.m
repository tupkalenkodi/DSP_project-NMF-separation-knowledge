% beta-divergence (Fevotte paper) 
function d = beta_div(P, WH, beta)
    switch beta
        case 0
            R = P ./ WH;
            d = sum(R(:) - log(R(:)) - 1);
        case 1
            R = P ./ WH;
            d = sum(P(:) .* log(R(:)) - P(:) + WH(:));
        otherwise
            d = sum(P(:) .^ beta + (beta - 1) * WH(:) .^ beta ...
                - beta * P(:) .* WH(:) .^ (beta - 1)) / (beta * (beta - 1));
    end
end
