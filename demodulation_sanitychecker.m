clearvars % remove all data
close all % close all figures

date = '20190930'; %yyyymmdd
time = '190000'; %hhmmss
version = '000'; % WALDO has two copies 000 N/S 001 E/W
location = 'LP'; %WALDO identifier
fname = ['data/' date '/' location date(3:end) time '_' version '.mat'];

transmitter_id = 'NML'; % NLK (west) NML (central) NAA (east)

%populates all the variables from the dataset.
%currently using data, Fs (sampling frequency)
matLoadExcept(fname, {});

baseband_signal = mix_down(data,Fs,transmitter_id);
phase_signal = MSK_demodulate(baseband_signal, Fs, transmitter_id);