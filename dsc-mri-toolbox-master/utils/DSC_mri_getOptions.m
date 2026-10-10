function [optionsOUT]=DSC_mri_getOptions()
% DSC_mri_getOptions - default options for the DSC-MRI toolbox as used by suMRak.
%
% suMRak patch SUMRAK_DEFAULTS_v1 (2026-10-10): defaults changed from the
% human 1.5 T toolbox values to rodent, brain-extracted, absolute-unit use.
% Changed fields are marked [suMRak]. Field names stay Italian because the
% toolbox reads them; DSCSettings translates them for display.
%
% Constants (see claude/dsc-quantification-notes.md in the suMRak project):
%   par.kh  = (1 - Hct_LV)/(1 - Hct_SV)
%             Hct_LV 0.435: median of male 41.5 % and female 45.65 %
%             C57BL/6J, 3-7 months (Mazzaccara et al., PLoS One 2008;3:e3772)
%             Hct_SV/Hct_LV 0.70: middle of 0.62-0.77 regional brain range in
%             rat (Cremer & Seville, JCBFM 1983;3:254-256)
%             -> kh = 0.565/0.6955 = 0.81  (male 0.82, female 0.80)
%             Replace with your own measured hematocrit when available.
%   par.rho = 1.04 g/ml brain tissue density (Rempp et al., Radiology
%             1994;193:637-641; Knutsson et al., MAGMA 2010;23:1-21)

% Display
optionsOUT.display=1; % 0 off, 1 text, 2 text + figures (AIF), 3 debug
optionsOUT.waitbar=1; % 0 off, 1 on

% Data preparation
optionsOUT.mask.npixel=50;      % [suMRak] was 300: smallest connected component kept
                                % (data are usually brain-extracted already)
optionsOUT.conc=0;              % 0 = input is signal (suMRak cannot pass concentration)

% S0 / bolus arrival
optionsOUT.S0.nSamplesMin=3;    % samples always treated as baseline
optionsOUT.S0.nSamplesMax=29;   % [suMRak] was 12: cap on baseline samples (uses up to 28);
                                % arrival detection stops earlier if the bolus comes sooner
optionsOUT.S0.thresh=0.05;      % relative deviation that marks bolus arrival

% AIF search
optionsOUT.aif.enable=1;
optionsOUT.aif.ricircolo=1;     % recirculation fit ON (needed when curves do not return to baseline)
optionsOUT.aif.nSlice=0;        % suMRak sets this from 'Slice For AIF Extraction'
optionsOUT.aif.semiasseMaggiore=0.5; % [suMRak] was 0.35: search the whole slice
optionsOUT.aif.semiasseMinore=0.5;   % [suMRak] was 0.15
optionsOUT.aif.pArea=0;         % [suMRak] was 0.4: whole-series AUC favours venous/tail voxels
optionsOUT.aif.pTTP=0.4;
optionsOUT.aif.pReg=0.05;
optionsOUT.aif.diffPicco=0.04;
optionsOUT.aif.nVoxelMax=6;
optionsOUT.aif.nVoxelMin=4;

% Quadratic Delta R2* - concentration correction for the AIF.
% Coefficients are 1.5 T gradient-echo whole-blood values and are not valid
% for spin echo or 7 T. The toolbox also applies it after the AIF fit, so it
% does not reach the maps. Keep disabled.
optionsOUT.qr.enable=0;
optionsOUT.qr.b=5.74e-4;
optionsOUT.qr.a=0.0076;
optionsOUT.qr.r=0.044;

% Deconvolution
optionsOUT.deconv.SVD.threshold=0.2;
optionsOUT.deconv.SVD.residual=0;   % [suMRak] was 1: residues are not used by suMRak (saves ~200 MB)
optionsOUT.deconv.cSVD.threshold=0.1;
optionsOUT.deconv.cSVD.residual=0;  % [suMRak] was 1
optionsOUT.deconv.oSVD.OIthres=0.035;
optionsOUT.deconv.oSVD.OIcounter=1;
optionsOUT.deconv.oSVD.residual=0;  % [suMRak] was 1
optionsOUT.deconv.SS.residual=0;
optionsOUT.deconv.method={'cSVD'};  % [suMRak] suMRak overrides from the Method buttons

% Proportionality constants
optionsOUT.par.kh=0.81;   % [suMRak] was 1: (1-Hct_LV)/(1-Hct_SV), mouse (see header)
optionsOUT.par.rho=1.04;  % [suMRak] was 1: brain density, g/ml
optionsOUT.par.kvoi=1;    % cancels between tissue and AIF; leave at 1

end
