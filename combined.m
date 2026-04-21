clearvars % remove all data
close all % close all figures

date = '20190930'; %yyyymmdd
location = 'LP'; %WALDO identifier
N = 180000000;
Fs = 100000; 
transmitter_id = 'NML'; % NLK (west) NML (central) NAA (east)

time_range = [1930,2000,2030];
direction = ["000","001"]; %000 - NS 001 - EW

decimated_N = N/Fs; % 1 sample a second
total_points = length(time_range)*decimated_N;


hours = floor(time_range/100);
minutes = mod(time_range,100);

time_seconds = hours*3600 + minutes*60;

tot_t = linspace(time_seconds(1), time_seconds(end), total_points);
amplitude = nan(total_points,2); %second dimension is orientation
phase = nan(total_points,2); %second dimension is orientation

i = 0;
for time = time_range
    j = 1; %reset orientation index for next time step
    for version = direction
        fname = ['data/' date '/' location date(3:end) num2str(time) '00' '_' char(version) '.mat'];
        %populates all the variables from the dataset.
        %currently using data, Fs (sampling frequency)
        matLoadExcept(fname, {});
        t = (0:N-1)'/(Fs); % 30 min interval
        %% Filtering
        %downmix
        baseband_signal = mix_down(data,Fs,transmitter_id);

        %lowpass filter
        b1 = fir1(400, 200/(Fs/2), 'low');
        bb_filt = filtfilt(b1,1,baseband_signal);
        
        %% Grab decimated amplitude data
        avg = movmean(bb_filt, Fs);
        a = abs(avg(1:Fs:end));
        amplitude(i*decimated_N+1:(i+1)*decimated_N,j) = a;
        clear avg A_med

        %% Demodulate
        [z_rot, phi_0, phi_1, phi1_t, z_msk, aI_t, aQ_t, t1] = MSK_demodulate(bb_filt, Fs, transmitter_id);

         u_avg = movmean(z_rot, Fs);          % 1-second phasor average
         u_dec = u_avg(1:Fs:end);
         phi_deg = unwrap(rad2deg(angle(u_dec)));
         phase(i*decimated_N+1:(i+1)*decimated_N,j) = phi_deg;

         clear z_rot phi_0 phi_1 phi1_t z_msk aI_t aQ_t t1 z_rot

        j = j + 1; %next orientation index
    end
    i = i + 1; % next timestep index
end
figure
plot(tot_t,amplitude(:,1))
xlabel('Time (seconds)')
ylabel('Amplitude (dB)')
figure
plot(tot_t,(phase(:,1)))
xlabel('Time (seconds)')
ylabel('Phase (deg)')
