function baseband_signal = mix_down(broadband_signal,Fs,transmitter)
keys = ["NLK", "NML", "NAA"];
vals = [24.8,   25.2, 24.0];
ft = dictionary(keys,vals);
f0 = ft(transmitter);

t = (0:length(broadband_signal)-1)'/Fs;

baseband_signal = broadband_signal .* exp(-1j*2*pi*f0*t);
clear t % free time array for memory availability
end

