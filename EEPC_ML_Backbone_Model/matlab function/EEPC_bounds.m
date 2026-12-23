function [RU,MU,RL,ML] = EEPC_bounds(row,z,layout,Ke,Mye,Ks,thetaC)
% Held-out absolute relative errors. Rows MISO, MIMO, XGBoost. Columns Ke, Mye, Ks, thetaC.
mu = [0.08225050702836603 0.07598143449524238 0.17251922831307176 0.17323895820176877;
    0.10066248049034872 0.055466097889527964 0.16416977636413652 0.13057998974148424;
    0.08688956587104853 0.06711073783701839 0.1820634820646483 0.2436716339142527];
sigma = [0.11008539057069273 0.07592100835251353 0.14518838341624324 0.14831422843391207;
    0.16603754984495736 0.09940828888911754 0.1547435835434841 0.14352118952896842;
    0.13755817470114123 0.06562671170191726 0.19389796714472415 0.37642198115998454];
validateattributes(z,{'numeric'},{'scalar','>=',0,'<=',2});
k = mu(row,:) + z*sigma(row,:);
v = [Ke Mye Ks thetaC];
[RU,MU] = bound(v./(1-k),layout);
[RL,ML] = bound(v./(1+k),layout);
end
function [R,M] = bound(v,layout)
th = v(4); Mc = v(2)+v(3)*th;
R = [0 v(2)/v(1) th]; M = [0 v(2) Mc];
if strcmp(layout,'8-bolt')
    R = [R th+0.005 th+0.02]; M = [M 0.2*Mc 0.2*Mc];
end
end
