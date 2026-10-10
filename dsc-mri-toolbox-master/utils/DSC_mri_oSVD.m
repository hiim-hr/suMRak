function [res_osvd]=DSC_mri_oSVD(conc,aif,mask,options)
% DSC_mri_oSVD - block-circulant SVD deconvolution with oscillation-index
% regularisation (oSVD; Wu et al., Magn Reson Med 2003;50:164-174).
%
% suMRak patch OSVD_TR_FIX_v1 (2026-10-10):
%   The original toolbox computed the residue as V*W1*(U'*c) without the
%   1/TR factor that DSC_mri_SVD and DSC_mri_cSVD apply, so the oSVD CBF
%   map was CBF*TR instead of CBF (1/s). The factor is added below. The
%   oscillation index is scale-invariant, so the selected truncation per
%   voxel is unchanged.
%
% Inputs
%   conc    - 4D concentration (Delta R2 or R2*) curves [nR x nC x nS x nT]
%   aif     - arterial input function [1 x nT] or [nT x 1]
%   mask    - 3D logical mask
%   options - toolbox options; uses options.tr, options.deconv.oSVD.*
%
% Output
%   res_osvd.map      - max of residue function = CBF in 1/s (when TR in s)
%   res_osvd.OI       - oscillation index of the accepted residue
%   res_osvd.residual - residue functions (if options.deconv.oSVD.residual)

if options.display > 1
    disp('    Method: oSVD');
    disp(['    OI: ' num2str(options.deconv.oSVD.OIthres,'%1.3f') ]);
end

% 1) Block-circulant AIF matrix (zero padded to 2*nT)
nTpad=2*options.nT;
columnG=zeros(nTpad,1);
columnG(1)=aif(1);
columnG(options.nT)=(aif(options.nT-1)+4*aif(options.nT))/6;
columnG(options.nT+1)=aif(options.nT)/6;
for k=2:(options.nT-1)
    columnG(k)=(aif(k-1)+4*aif(k)+aif(k+1))/6;
end
rowG=zeros(1,nTpad);
rowG(1)=columnG(1);
for k=2:nTpad
    rowG(k)=columnG(nTpad+2-k);
end

G=toeplitz(columnG,rowG);
OIthres=options.deconv.oSVD.OIthres;
OIcounter=options.deconv.oSVD.OIcounter;

% 2) Residue function and CBF for each voxel
res_osvd.map=zeros(options.nR,options.nC,options.nS);
res_osvd.OI=zeros(options.nR,options.nC,options.nS);
if options.deconv.oSVD.residual
    res_osvd.residual=zeros(options.nR,options.nC,options.nS,nTpad);
end

[U,S,V]=svd(G);
W=diag(1./diag(S));

if options.waitbar
    hw_osvd=waitbar(0,'Computing CBF by oSVD');
end

for r=1:options.nR
    if options.waitbar
        waitbar((r-1)/(options.nR),hw_osvd);
    end
    for c=1:options.nC
        for s=1:options.nS
            if mask(r,c,s)
                vettConc=zeros(nTpad,1);
                vettConc(1:options.nT)=reshape(conc(r,c,s,:),options.nT,1);
                W1 = W;
                for threshold=5:5:95
                    W1(S<threshold/100*S(1,1))=0;
                    % OSVD_TR_FIX_v1: 1/TR added (was V*W1*(U'*vettConc))
                    vettRes=(1/options.tr)*V*W1*(U'*vettConc);
                    O=0;L=length(vettRes);
                    for j1=3:L
                        O=O+abs(vettRes(j1)-2*vettRes(j1-1)+vettRes(j1-2));
                    end
                    OI=1/L*1/max(vettRes)*O;

                    if OI<OIthres(OIcounter)
                        break
                    end
                end

                res_osvd.map(r,c,s)=max(vettRes);
                res_osvd.OI(r,c,s)=OI;
                if options.deconv.oSVD.residual
                    res_osvd.residual(r,c,s,:)=vettRes;
                end
            end
        end
    end
end
if options.waitbar
    delete(hw_osvd)
end

end
