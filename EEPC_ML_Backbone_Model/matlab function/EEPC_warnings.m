function messages = EEPC_warnings(model,p,bolt,thetaC)
% Inputs are the original section dimensions, before ML thickness limits.
persistent ranges
if isempty(ranges)
    ranges = jsondecode(fileread(fullfile(fileparts(mfilename('fullpath')),'EEPC_ranges.json')));
end
messages = strings(0,1);
p.m = (p.pt-p.tbf)/2-0.8*p.tweld;
labels = ["Column flange to end-plate thickness (tcf/tep)" "Beam to column depth (hb/hc)" ...
    "Bolt diameter to end-plate thickness (db/tep)" "Bolt pitch to end-plate thickness (pt/tep)"];
ratios = [p.tcf/p.tep p.hb/p.hc p.d_b/p.tep p.pt/p.tep];
bounds = [0.5 1.8; 0.9 2.1; 0.55 2; 3 13.5];
for i=1:4
    if outside(ratios(i),bounds(i,:))
        messages(end+1,1) = labels(i)+" is "+fmt(ratios(i))+", outside the validity range of "+span(bounds(i,:))+".";
    end
end
switch string(model)
    case "MISO ANN", t=ranges.MISO;
    case "MIMO ANN", t=ranges.MIMO;
    case "XGBoost", t=ranges.XGB;
    otherwise, t=[];
end
if ~isempty(t)
    names=struct('m',"Distance m",'tep',"End-plate thickness (tep)",'d_b',"Bolt diameter (db)", ...
        'g',"Bolt gauge (g)",'tcf',"Column flange thickness (tcf)",'tcw',"Column web thickness (tcw)", ...
        'hb',"Beam depth (hb)",'hc',"Column depth (hc)",'fyP',"End-plate yield stress (fy)", ...
        'fyC',"Column yield stress (fy)",'fub',"Bolt ultimate stress (fu)");
    groups=struct('key',{},'lim',{},'bound',{},'upper',{},'scope',{},'same',{});
    for target=string(fieldnames(t.outputs))'
        inputs=t.outputs.(target);
        label=replace(replace(target,"theta_C","θc"),"All","MIMO");
        for key=string(fieldnames(inputs))'
            lim=inputs.(key);
            if ~outside(p.(key),lim), continue; end
            upper=p.(key)>lim(2); bound=lim(1+upper);
            idx=find(arrayfun(@(r) r.key==key && r.upper==upper && r.bound==bound,groups),1);
            if isempty(idx)
                groups(end+1)=struct('key',key,'lim',lim,'bound',bound,'upper',upper,'scope',label,'same',true);
            else
                groups(idx).scope=groups(idx).scope+", "+label;
                groups(idx).same=groups(idx).same && isequal(groups(idx).lim,lim);
            end
        end
    end
    for r=groups
        key=r.key; unit=" mm"; if startsWith(key,"f"), unit=" MPa"; end
        scope=" for "+r.scope;
        capped=any(key==["tcf","tcw"]); if capped, scope=""; end
        msg=names.(key)+" is "+fmt(p.(key))+unit+", ";
        if r.same
            msg=msg+"outside the training range"+scope+" ("+span(r.lim)+unit+").";
        else
            side="below the training minimum"; if r.upper, side="above the training maximum"; end
            msg=msg+side+" of "+fmt(r.bound)+unit+scope+".";
        end
        if capped, msg=msg+" The model uses "+fmt(r.bound)+" mm."; end
        messages(end+1,1)=msg;
    end
    if isfield(t.outputs,'All'), overall=t.outputs.All; else, overall=t.outputs.Mye; end
    if ~outside(p.d_b,overall.d_b)
        ix=find(abs(t.mByBoltMye(:,1)-p.d_b)<1e-8,1);
        if isempty(ix)
            messages(end+1,1)="The training data for Mye contain no specimens with "+bolt+" bolts.";
        else
            limits=t.mByBoltMye(ix,2:3);
            if outside(p.m,limits) && ~outside(p.m,overall.m)
                messages(end+1,1)="m = "+fmt(p.m)+" mm is outside the "+bolt+" training range for Mye ("+span(limits)+" mm).";
            end
        end
    end
end
if p.pt/p.tep<9
    rotation=(-35+8.5*p.pt/p.tep)/(p.hb-p.tbf);
    if rotation<thetaC
        estimate="";
        if rotation>0, estimate=" at about "+string(round(rotation*100,2))+"% rotation"; end
        messages(end+1,1)="Potential plate fracture near the weld seam"+estimate+", before bolt failure.";
    end
end
end
function tf=outside(v,lim)
tf=v<lim(1)-1e-9 || v>lim(2)+1e-9;
end
function s=fmt(x)
s=string(sprintf('%.12g',round(x,4)));
end
function s=span(v)
s=fmt(v(1)); if v(1)~=v(2), s=s+"–"+fmt(v(2)); end
end
