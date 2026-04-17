function  phase = MSK_demodulate(baseband_signal,Fs,transmitter)
keys = ["NLK", "NML", "NAA"];
vals = [200,   200, 200]; %symbol frequency (baud rate)
ft = dictionary(keys,vals);
f = ft(transmitter);

T = 1/f;
t = (0:numel(baseband_signal)-1).'/Fs;
f_off = 1/(2*T); % MSK tone offsets

%% Estimate the upper/lower tone, carrier, and MSK phases
% mix to MSK sidebands
z_plus  = baseband_signal.^2 .* exp(-1j*2*pi*(+f_off)*t);
z_minus = baseband_signal.^2 .* exp(-1j*2*pi*(-f_off)*t);

%average signal across symbol periods for phase estimate
estimator_window = floor(2*T*Fs);
phi_plus  = unwrap(angle(movmean(z_plus, estimator_window)));
phi_minus = unwrap(angle(movmean(z_minus, estimator_window)));

phi_0 = (phi_plus + phi_minus) / 4;
phi_1 = (phi_plus - phi_minus) / 4;
%% Combine carrier and MSK phase estimates into MSK signal and remove from baseband signal
%estimate the symbol-clock phase offset t1
%phi_1 is assumed constant across the estimator window by Gross
%Because I don't want to do a piecewise t1 estimate for each window,
%I am assuming it constant across the whole signal. May be bad. Sue me.
t1 = mod(-4*T*mean(phi_1)/(2*pi), 2*T);

%%% estimate I/Q amplitudes
z_est = baseband_signal .* exp(-1j*phi_0); % rough estimate of carrier signal

%I/Q estimator integral arguments
I_sig = real(z_est) .* cos(pi*t/(2*T) + phi_1);
Q_sig = imag(z_est) .* sin(pi*t/(2*T) + phi_1);

%integrate in each period with convolution
win_len = round(2*T*Fs); %window length
w = ones(win_len,1); %window

I_est = conv(I_sig,w,'same');
Q_est = conv(Q_sig,w,'same');

%grab I_est and Q_est at their corresponding bit periods

n0 = round(t1*Fs); %index of first full MSK bit in time sequence
step = round(2*T*Fs); %number of indices between two I/Q periods

%indices where I and Q should be evaluated at based on Gross integrals
idx_I = n0 + round(T*Fs) : step : length(baseband_signal);
idx_Q = n0 : step: length(baseband_signal);

aI = sign(I_est(idx_I)); % +1 positive, -1 negative 
aQ = sign(Q_est(idx_Q));

%full I/Q arrays for all sample points in time
aI_t = zeros(size(baseband_signal));
aQ_t = zeros(size(baseband_signal));

for k = 1:length(idx_I)
    i1 = idx_I(k);
    i2 = min(i1 + step - 1, length(baseband_signal));
    aI_t(i1:i2) = aI(k);
end

for k = 1:length(idx_Q)
    i1 = idx_Q(k);
    i2 = min(i1 + step - 1, length(baseband_signal));
    aQ_t(i1:i2) = aQ(k);
end

z_msk = aI*cos(pi*t/(2*T)+phi_1)-1j*aQ*sin(pi*t/(2*T)+phi_1);

%% Mix down the MSK signal from the baseband_signal
% THIS STILL NEEDS TO BE FILTERED down to slowly varying signals.
phase = angle(baseband_signal ./ z_msk);
end

