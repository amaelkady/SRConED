%##########################################################################################################
%##########################################################################################################
%##########################################################################################################
%#
%#  This script generate a full-range moment-rotation prediction for steel extended endplate connections
%   based on machine-learning models
%#
%#  Code by:    Dr Zizhou Ding, University of Southampton, UK
%#              Prof Ahmed Elkady, University of Southampton, UK
%#
%##########################################################################################################
%##########################################################################################################
%##########################################################################################################

% 2026c inference release. Keep all functions, model files and EEPC_ranges.json together.
%% INPUT DATA

Type   = "MIMO ANN"; % Model type: MISO ANN or MIMO ANN or XGBoost

Load   = "Asym";   % Joint/load configurations: Asym or Sym
Layout = "8-bolt"; % Bolt layout: 8-bolt or 10-bolt
StiffC = "Yes";    % Presence of column stiffeners: Yes or No

hc  =  300; % Column depth [mm]
bcf =  300; % Column flange width [mm]
tcw =  11;  % Column web thickness [mm]
tcf =  19;  % Column flange thickness [mm]

hb  =  600; % Beam depth [mm]
bbf =  220; % Beam flange width [mm]
tbw =  12;  % Beam web thickness [mm]
tbf =  19;  % Beam flange thickness [mm]

g     =  120;  % Horizontal distance between the bolt columns; i.e., bolt gauge distance [mm]
tep   =  12;   % Endplate thickness [mm]
ert   =  85;   % Distance from top tension bolt row center to endplate edge [mm]
pt    =  120;  % Distance between the tension bolt rows (above and below the beam flange) [mm]
tweld =  8;    % Weld leg length [mm]

d_b  = 20;  % Bolt nominal diameter [mm]
As   = 245; % Bolt stress area (threaded part) [mm2]

fyB =  355; % Yield    stress of beam [MPa]
fyC =  355; % Yield    stress of column [MPa]
fuC =  470; % Ultimate stress of column [MPa]
fyP =  355; % Yield    stress of endplate [MPa]
fuP =  470; % Ultimate stress of endplate [MPa]
fyb =  640; % Yield    stress of bolt [MPa]
fub =  800; % Ultimate stress of bolt [MPa]

showUncertainty = 0; % Flag for plotting uncertainty: 0/1
z               = 1; % Number of standard deviations to be considered: 0 to 2

%##########################################################################################################
%##########################################################################################################
%##########################################################################################################

%% Check input

if g>bcf || g>bbf
    errordlg('Bolt gauge length shall be smaller than the column flange width. Please check!','Error');
    return;
end

%% Compute backbone

% The predictor and uncertainty tables use the same model order.
row = find(strcmp(Type,{'MISO ANN','MIMO ANN','XGBoost'}));
if isempty(row)
    error('Choose MISO ANN, MIMO ANN or XGBoost.');
end
families = {'ANN_MISO','ANN_MIMO','XGBoost'};
[R,M,Ke,My,Mye,Ks,thetaC] = EEPC_predict(families{row},pt,tep,tcf,tcw,hb,hc, ...
    d_b,fyP,fyC,fub,StiffC,Load,g,Layout,tbf,tweld);

%% Plot backbone

figure('position',[100 100 400 300],'color','white');
hold on; grid on; box on;
set(gca, 'fontname', 'times', 'fontsize',18);
plot(R*100, M,'-ok','linewidth',1,'DisplayName',char(Type));

out{1}=['\itK\rm_{e } = ',num2str(round(Ke)), ' kN.m/rad'];
out{2}=['\itM\rm_{y } = ',num2str(round(My)), ' kN.m'];
out{3}=['\itM\rm_{ye} = ',num2str(round(Mye)),' kN.m'];
out{4}=['\itM\rm_{c } = ',num2str(round(Mye+Ks*(thetaC))) ,' kN.m'];
out{5}=['\it\theta\rm_{c }  = ',num2str(round(thetaC*10000)/100) ,' % rads'];

text(1.02*R(end-1)*100, 0.75*((Mye+Ks*(thetaC))),out,'fontname','times','fontsize',13); % out

xlim([0 1.2*R(end)*100]);
ylim([0 1.2*((Mye+Ks*(thetaC)))]);

xlabel('\it\theta\rm [% rad]');
ylabel('\itM\rm [kN.m]');

%% Plot uncertainty

if showUncertainty==1

    [R_bound_U,M_bound_U,R_bound_L,M_bound_L] = EEPC_bounds(row,z,Layout,Ke,Mye,Ks,thetaC);

    plot(R_bound_U*100, M_bound_U,'--','Color',[0.6 0.6 0.6],'linewidth',0.5,'HandleVisibility','off');
    plot(R_bound_L*100, M_bound_L,'--','Color',[0.6 0.6 0.6],'linewidth',0.5,'HandleVisibility','off');

    xlim([0 1.2*max([R R_bound_U R_bound_L])*100]);
    ylim([0 1.2*max([M M_bound_U M_bound_L])]);
end

%% Validity, training ranges and potential plate fracture
geometry = struct('tcf',tcf,'tcw',tcw,'hb',hb,'hc',hc,'tep',tep,'tbf',tbf, ...
    'tweld',tweld,'pt',pt,'g',g,'d_b',d_b,'fyP',fyP,'fyC',fyC,'fub',fub);
messages = EEPC_warnings(Type,geometry,"M"+string(d_b),thetaC);
if ~isempty(messages)
    warning('EEPC:ModelWarnings','%s',char(strjoin("- "+messages,newline)));
end
