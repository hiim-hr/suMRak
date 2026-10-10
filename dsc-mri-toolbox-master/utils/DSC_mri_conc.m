function [conc,S0map,bolus]=DSC_mri_conc(volumes,mask,options)
% DSC_mri_conc - concentration (Delta R2 / R2*) curves and S0 maps.
%   conc = -(kvoi/TE) * log(S(t)/S0)
%
% suMRak patch S0_SLICE_FIX_v1 (2026-10-10), in DSC_mri_S0 below:
%   1) The slice-mean signal used to detect bolus arrival indexed
%      volumes(... + nS*(s-1)) instead of volumes(... + nR*nC*(s-1)), so
%      every slice's arrival was detected on shifted slice-1 data. Fixed.
%   2) Slices with an empty mask (e.g. a blank last slice after brain
%      extraction) produced NaN means and a spurious bolus position of 2,
%      which then entered DSC_mri_cbv_lc through min(bolus)/mean(bolus).
%      Empty slices are now skipped and given the median valid position.
%   3) nSamplesMax is capped at nT-1 so the search cannot index past the
%      end of the series.
%
% Inputs
%   volumes - 4D signal [nR x nC x nS x nT]
%   mask    - 3D mask
%   options - uses par.kvoi, te, S0.nSamplesMin/Max, S0.thresh, display, waitbar
%
% Outputs
%   conc  - 4D concentration curves (1/s when TE is in s)
%   S0map - 3D baseline signal
%   bolus - per-slice number of baseline samples used for S0

if options.display > 0
    disp(' ')
    disp('Calculating concentration...');
end

[S0map,bolus]=DSC_mri_S0(volumes,mask,options);

conc=zeros(size(volumes));

ind=find(mask);
k=options.nR*options.nC*options.nS;
if options.waitbar
    hw=waitbar(0,'Calculating concentration...');
end

for t=1:options.nT
    if options.waitbar
        waitbar((t-1)/options.nT,hw)
    end
    step1=volumes(ind+k*(t-1))./S0map(ind);
    conc(ind+k*(t-1))=-(options.par.kvoi/options.te).*log(step1);
end

if options.waitbar
    delete(hw);
end

end

%%
function [S0map,bolus]=DSC_mri_S0(volumes,mask,options)
% Bolus arrival and S0:
% 1) On the slice-mean signal, start with the first nSamplesMin samples and
%    keep adding the next sample while its relative difference from the
%    running mean is below S0.thresh (stop at nSamplesMax). The last
%    accepted sample is dropped (conservative).
% 2) S0 = mean of those baseline samples, voxel by voxel.

nSamplesMin=options.S0.nSamplesMin;
nSamplesMax=min(options.S0.nSamplesMax, options.nT-1);
thresh=options.S0.thresh;

S0map=zeros(options.nR,options.nC,options.nS);
bolus=nan(1,options.nS);
mean_signal=nan(options.nS,options.nT);

if options.waitbar
    hw=waitbar(0,'Retrieving S0...');
end
sliceOffset=options.nR*options.nC;          % S0_SLICE_FIX_v1
volOffset=options.nR*options.nC*options.nS;
for s=1:options.nS
    indMask=find(mask(:,:,s));
    if isempty(indMask)
        continue
    end
    for t=1:options.nT
        if options.waitbar
            waitbar((options.nT*(s-1)+(t-1))/(options.nT*options.nS),hw);
        end
        mean_signal(s,t)=mean(volumes(indMask+volOffset*(t-1)+sliceOffset*(s-1)));
    end
end

for s=1:options.nS
    if all(isnan(mean_signal(s,:)))
        continue   % empty slice: S0 stays 0, bolus filled in below
    end
    ciclo=true;
    pos=nSamplesMin;
    while ciclo
        mean_val=mean(mean_signal(s,1:pos));
        if abs((mean_val-mean_signal(s,pos+1))/mean_val)<thresh
            pos=pos+1;
        else
            ciclo=false;
            pos=pos-1; % conservative: drop the last sample before injection
        end
        if pos==nSamplesMax
            ciclo=false;
            pos=pos-1;
        end
    end

    if (options.display > 2)||((s==round(0.5*options.nS))&&options.display > 1)
        hf_s0=figure();
        subplot(1,2,1)
        plot(options.time,mean_signal(s,:),'b+-')
        hold on
        plot(options.time(pos),mean_signal(s,pos),'ro')
        xlabel(['S0 computed from first ' num2str(pos) ' samples.'])
        xlim([options.time(1) options.time(end)])
        title(['Slice ' num2str(s) '/' num2str(options.nS) ' - bolus arrival time'])
        subplot(1,2,2)
        imagesc(mask(:,:,s).*mean(volumes(:,:,s,1:pos),4)),colorbar
        title('S0')
        if options.display > 2
            pause()
            try
                close(hf_s0)
            catch
            end
        end
    end

    S0map(:,:,s)=mask(:,:,s).*mean(volumes(:,:,s,1:pos),4);
    bolus(s)=pos;
end

valid=~isnan(bolus);
if any(valid)
    bolus(~valid)=round(median(bolus(valid)));
else
    bolus(:)=nSamplesMin;
end

if options.waitbar
    try
        delete(hw);
    catch
    end
end
end
