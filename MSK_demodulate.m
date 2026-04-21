function [z_rot, phi_0, phi_1, phi1_t, z_est, z_msk, valI_all, valQ_all, aI_t, aQ_t, t1] = MSK_demodulate(baseband_signal, Fs, transmitter)
%MSK_DEMODULATE Gross-style MSK demodulation using blockwise trapz integrals.
%
% Inputs
%   baseband_signal : complex baseband signal
%   Fs              : sample rate [Hz]
%   transmitter     : "NLK", "NML", or "NAA"
%
% Outputs
%   z_rot           : complex signal after MSK removal
%   phi_0           : dense carrier phase estimate
%   phi_1           : dense MSK phase estimate
%   phi1_t          : piecewise-constant phi1 used in reconstruction
%   z_msk           : reconstructed MSK signal
%   aI_t, aQ_t      : piecewise-constant I/Q symbol sequences
%   t1              : global symbol-clock offset [s]

    % -----------------------------
    % Transmitter baud rate
    % -----------------------------
    keys = ["NLK", "NML", "NAA"];
    vals = [200,   200,   200];
    ft = dictionary(keys, vals);
    baud = ft(transmitter);

    T = 1 / baud;
    N = numel(baseband_signal);
    t = (0:N-1).' / Fs;
    % -----------------------------
    % Estimate phi+ and phi-
    % -----------------------------
    f_off = 1 / (2*T);

    z2 = baseband_signal.^2;
    z_plus  = z2 .* exp(-1j * 2*pi * (+f_off) * t);
    z_minus = z2 .* exp(-1j * 2*pi * (-f_off) * t);


    a = 0.75*T;%time interval 
    estimator_window = max(1, round(a*Fs));
    dt = 1/Fs;

    phi_plus  = unwrap(angle(dt*filter(ones(estimator_window,1),1,z_minus)));
    phi_minus = unwrap(angle(dt*filter(ones(estimator_window,1),1,z_plus)));

    phi_0 = (phi_plus + phi_minus) / 4;
    phi_1 = (phi_plus - phi_minus) / 4;

    % -----------------------------
    % Global clock offset from robust phi1
    % -----------------------------
    phi1_const = median(phi_1, 'omitnan');
    t1 = mod(-(2*T/pi) * phi1_const, 2*T);
    carrier_arg = pi * t / (2*T);

    % Use robust scalar phi0 for I/Q estimation
    z_est = baseband_signal .* exp(-1j * phi_0);

    % -----------------------------
    % Block indexing on 2T grid
    % -----------------------------
    step = round(2*T*Fs);         % samples per 2T block
    i_offset = round(T*Fs);       % I branch offset by T
    n0 = round(t1*Fs);            % sample offset of symbol clock

    idx = (1:N).';
    block_id = floor((idx - n0) / step) + 1;
    valid = block_id >= 1;

    % Blockwise phi1 estimate (troublshooting)
    phi1_block = accumarray(block_id(valid), phi_1(valid), [], @median);
    nBlocks = numel(phi1_block);

    % -----------------------------
    % Build piecewise phi1_t
    % -----------------------------
    phi1_t = phi_1;
    % phi1_t = zeros(N,1);
    % for m = 1:nBlocks
    %     q1 = n0 + (m-1)*step + 1;
    %     if q1 > N
    %         break
    %     end
    %     q2 = min(q1 + step - 1, N);
    %     phi1_t(q1:q2) = phi1_block(m);
    % end

    % Fill leading region before first valid block
    first_assigned = find(phi1_t ~= 0, 1, 'first');
    if ~isempty(first_assigned) && first_assigned > 1
        phi1_t(1:first_assigned-1) = phi1_t(first_assigned);
    elseif isempty(first_assigned)
        error('phi1_t was never assigned.');
    end

    % -----------------------------
    % Explicit block integrals for I/Q
    % -----------------------------
    valQ_all = nan(nBlocks,1);
    aQ = nan(nBlocks,1);
    valI_all = nan(nBlocks,1);
    aI = nan(nBlocks,1);

    for m = 1:nBlocks
        % ----- Q block
        q1 = n0 + (m-1)*step + 1;
        if q1 <= N
            q2 = min(q1 + step - 1, N);
            idxQ = q1:q2;

            thetaQ = carrier_arg(idxQ) + phi1_t(idxQ);
            valQ = (1/T) * trapz(t(idxQ), imag(z_est(idxQ)) .* sin(thetaQ));
            valQ_all(m) = valQ;
            aQ(m) = sign(valQ);
            if aQ(m) == 0
                aQ(m) = 1;
            end
        end

        % ----- I block
        i1 = n0 + i_offset + (m-1)*step + 1;
        if i1 <= N
            i2 = min(i1 + step - 1, N);
            idxI = i1:i2;

            thetaI = carrier_arg(idxI) + phi1_t(idxI);
            valI = (1/T) * trapz(t(idxI), real(z_est(idxI)) .* cos(thetaI));
            valI_all(m) = valI;
            aI(m) = sign(valI);
            if aI(m) == 0
                aI(m) = 1;
            end
        end
    end

    % -----------------------------
    % Expand I/Q sequences to full time vectors
    % -----------------------------
    aQ_t = zeros(N,1);
    aI_t = zeros(N,1);

    for m = 1:nBlocks
        % Q fill
        q1 = n0 + (m-1)*step + 1;
        if q1 <= N && ~isnan(aQ(m))
            q2 = min(q1 + step - 1, N);
            aQ_t(q1:q2) = aQ(m);
        end

        % I fill
        i1 = n0 + i_offset + (m-1)*step + 1;
        if i1 <= N && ~isnan(aI(m))
            i2 = min(i1 + step - 1, N);
            aI_t(i1:i2) = aI(m);
        end
    end

    % Fill any leading/trailing zeros from nearest assigned values
    q_valid = find(aQ_t ~= 0);
    if isempty(q_valid)
        error('aQ_t was never assigned.');
    end
    aQ_t(1:q_valid(1)-1) = aQ_t(q_valid(1));
    aQ_t(q_valid(end)+1:end) = aQ_t(q_valid(end));

    i_valid = find(aI_t ~= 0);
    if isempty(i_valid)
        error('aI_t was never assigned.');
    end
    aI_t(1:i_valid(1)-1) = aI_t(i_valid(1));
    aI_t(i_valid(end)+1:end) = aI_t(i_valid(end));

    % -----------------------------
    % Reconstruct MSK and remove it
    % -----------------------------
    b_t = ones(size(aI_t));
    b_t(aI_t==aQ_t) = -1;

    theta_t = zeros(size(aI_t));
    theta_t(aI_t == -1) = pi;

    phi_msk = theta_t + b_t.*(pi*t/2/T+phi_1) ;

    z_msk = exp(1j*phi_msk);

    % z_msk = (aI_t .* cos(theta) - 1j * aQ_t .* sin(theta))*e;

    z_rot = baseband_signal ./ z_msk;
end