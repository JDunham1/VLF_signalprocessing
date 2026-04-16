clearvars % remove all data
close all % close all figures

date = '20190930'; %yyyymmdd
time = '190000'; %hhmmss
version = '000'; % WALDO has two copies 000 and 001
location = 'LP'; %WALDO identifier
fname = ['data/' date '/' location date(3:end) time '_' version '.mat'];

transmitter_id = 'NML'; % NLK (west) NML (central) NAA (east)

%populates all the variables from the dataset.
%currently using data, Fs (sampling frequency)
matLoadExcept(fname, {});

baseband_signal = mix_down(data,Fs,transmitter_id);
clear data % get rid of broadband signal for memory availablility

% two-sided spectrum
F = fftshift(fft(baseband_signal));  % too much memory consumption for office PC

N = length(F);
f = (-N/2:N/2-1)*Fs/N;

figure
plot(f, abs(F))
xlabel('Frequency (Hz)')
ylabel('|X(f)|')
grid on

clear f F % get rid of Frequency Domain signal for memory availability

%FIR filter
N = 200; % order
fc = 3000; % cutoff frequency
Wn = fc/(Fs/2); % normalized cutoff frequency
b = fir1(N,Wn,'low'); %fir filter

baseband_filt = filtfilt(b,1,baseband_signal);
clear b % get rid of filter for memory availability

F_filt = fftshift(fft(baseband_filt));
clear baseband_filt
N = length(F_filt);
f = (-N/2:N/2-1)*Fs/N;

figure
plot(f,abs(F_filt))
xlabel('Frequency (Hz)')
ylabel('|X(f)|')
grid on
