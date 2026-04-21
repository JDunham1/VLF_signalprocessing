clearvars % remove all data
close all % close all figures

date = '20190930'; %yyyymmdd
time = '200000'; %hhmmss
version = '000'; % WALDO has two copies 000 N/S 001 E/W
location = 'LP'; %WALDO identifier
fname = ['data/' date '/' location date(3:end) time '_' version '.mat'];

transmitter_id = 'NML'; % NLK (west) NML (central) NAA (east)

%populates all the variables from the dataset.
%currently using data, Fs (sampling frequency)
matLoadExcept(fname, {});
N = length(data);
t = (0:N-1)'/(Fs); % 30 min interval

%% Filtering
% bandpass filter
% f0 = 25200;       % center frequency
% bw = 500;         % bandwidth (start here)
% b = fir1(400, [(f0-bw)/(Fs/2), (f0+bw)/(Fs/2)], 'bandpass');
% data_bp = filtfilt(b,1,data);

%downmix
baseband_signal = mix_down(data,Fs,transmitter_id);

%lowpass filter
b1 = fir1(400, 200/(Fs/2), 'low');
bb_filt = filtfilt(b1,1,baseband_signal);

avg = movmean(bb_filt, Fs);
dec = avg(1:Fs:end);
a = abs(dec);

figure
plot(t(1:Fs:end),20*log10(a))
clear avg

%% Phase Demodulate
clear z_rot phi_0 phi_1 phi1_t z_msk aI_t aQ_t t1
[z_rot, phi_0, phi_1, phi1_t, z_est, z_msk, valI_t, valQ_t, aI_t, aQ_t, t1] = MSK_demodulate(bb_filt, Fs, transmitter_id);

u_avg = movmean(z_rot, Fs);          % 1-second phasor average
u_dec = u_avg(1:Fs:end);
phi_deg = rad2deg(angle(u_dec));

figure
plot(t(1:Fs:end), unwrap(phi_deg))


%% Debugging
Nshort = round(0.005*10*Fs);  % ~ 10 ms, adjust as needed

figure
subplot(2,2,1)
plot(t(1:Nshort), (angle(bb_filt(1:Nshort))))
title('angle(z\_corrected)')

T = 1/200;
hold on
for k = 0:10
    xline(k*T)
end

subplot(2,2,2)
plot(t(1:Nshort), unwrap(phi_1(1:Nshort)), t(1:Nshort), unwrap(phi1_t(1:Nshort)))
legend('\phi_1','\phi_{1,t}')
title('phi1 estimate vs blockwise phi1')

subplot(2,2,3)
plot(t(1:Nshort), unwrap(angle(z_msk(1:Nshort))))
title('angle(z\_msk)')

subplot(2,2,4)
plot(t(1:Nshort), unwrap(angle(z_rot(1:Nshort))))
title('angle(z\_rot)')

figure
subplot(2,2,1)
plot(valI_t,'.-')
yline(0)
title('valI')

subplot(2,2,2)
plot(valQ_t, '.-')
yline(0)
title('valQ')

subplot(2,2,3)
plot(abs(valI_t), '.-')
title('|valI|')

subplot(2,2,4)
plot(abs(valQ_t), '.-')
title('|valQ|')

%sanity check of phi0 and phi1
%via gross 2phi0+pi*t/T+2phi1 = baseband9_signal_angle**2
figure
test = 2*phi_0(1:Nshort)+pi*t(1:Nshort)/200+2*phi_1(1:Nshort);
plot(t(1:Nshort),unwrap(angle(baseband_signal(1:Nshort).^2)),t(1:Nshort),-test);
legend('\angle z(t)^2','2\phi_0+2\phi_1+\pi t/T')

figure
subplot(1,2,1)
plot(t(1:Nshort),phi_0(1:Nshort))
title('\phi_0')

subplot(1,2,2)
plot(t(1:Nshort),phi_1(1:Nshort))
title('\phi_1')