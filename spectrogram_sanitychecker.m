%spectrogram sanity checker

time = 2330; % in form hhmm
%file name buildr
fname = ['data/20190930/LP190930'... 
         num2str(time)...
         '00_000.mat']; %ss_version.mat
matLoadExcept(fname,{})

spectrogram(data, 4096, 2048, 4096, Fs, 'yaxis')