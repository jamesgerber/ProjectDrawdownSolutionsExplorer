function MapFAOCropBurningCSV(csvfile,out_dir)
% MapFAOCropBurningCSV  Make one country-level map for each response
% variable written by FAOCropBurningCSV.
%
%   MapFAOCropBurningCSV
%   MapFAOCropBurningCSV(csvfile)
%   MapFAOCropBurningCSV(csvfile,out_dir)
%
% If csvfile is omitted, the newest AgResidue_*.csv in the current
% directory is used.  If out_dir is omitted, maps are written to
% CropBurningMaps_<year>.
%
% This follows the same loop structure as MapCropburning.m and
% MapCropBurningMethane.m: loop over ISOlist from inputdatafiles/
% countrynames.txt, use M49list only to look up the matching row in the
% AgResidue CSV, then call getgeo41_g0(ISOlist{j}).  FAO aggregate rows
% (World, Africa, Annex I countries, etc.) are simply not in ISOlist and
% are skipped.

if nargin < 1 || isempty(csvfile)
    d = dir('AgResidue_*.csv');
    if isempty(d)
        error('MapFAOCropBurningCSV:noCSV', ...
            'No AgResidue_*.csv found in %s',pwd);
    end
    [~,idx] = max([d.datenum]);
    csvfile = d(idx).name;
end

DS = readgenericcsv(csvfile);

YYYY = local_get_year(DS);
if nargin < 2 || isempty(out_dir)
    out_dir = sprintf('CropBurningMaps_%d',YYYY);
end
if ~exist(out_dir,'dir')
    mkdir(out_dir);
end

% Country name/code table used by the other CropBurning codes.
thisdir = fileparts(mfilename('fullpath'));
countrynames = readgenericcsv( ...
    fullfile(thisdir,'inputdatafiles','countrynames.txt'),1,tab,1);

ISOlist = local_strings(local_get_field(countrynames,'ISO-alpha3 code'));
M49list = local_m49(local_get_field(countrynames,'M49 code'));

csv_m49 = local_m49(local_get_field(DS,'FAO_M49Code'));
if isempty(csv_m49)
    error('MapFAOCropBurningCSV:noM49', ...
        'Could not find FAO_M49Code in %s',csvfile);
end
n_csv = numel(csv_m49);

% One map per response variable in the CSV.
variable_names = { ...
    'Residue_total_kt', ...
    'Burning_Residue_total_kt', ...
    'Burning_Residue_CH4_kt', ...
    'Residue_NO2_kt', ...
    'Burning_Residue_NO2_kt'};

file_tags = { ...
    'ResidueTotal', ...
    'BurningResidueTotal', ...
    'BurningResidueCH4', ...
    'ResidueN2O', ...
    'BurningResidueN2O'};

map_titles = { ...
    'Crop residue emissions (FAO)', ...
    'Crop residue burning emissions (FAO)', ...
    'Crop residue burning CH4 emissions (FAO)', ...
    'Crop residue N2O emissions (FAO)', ...
    'Crop residue burning N2O emissions (FAO)'};

units = { ...
    'kt CO2-eq', ...
    'kt CO2-eq', ...
    'kt CH4', ...
    'kt N2O', ...
    'kt N2O'};

for k = 1:numel(variable_names)
    vals = local_numeric(local_get_field(DS,variable_names{k}));
    if isempty(vals) || numel(vals) < n_csv
        warning('MapFAOCropBurningCSV:missingField', ...
            'Skipping %s: field not found or wrong length', ...
            variable_names{k});
        continue;
    end

    map = datablank;

    for j = 1:numel(ISOlist)
        ISO = ISOlist{j};
        if isempty(ISO) || any(strcmpi(ISO,{'','-','NA'}))
            continue;
        end

        M49 = M49list(j);
        if ~isfinite(M49)
            continue;
        end

        krow = find(csv_m49 == M49,1);
        if isempty(krow) || ~isfinite(vals(krow))
            continue;
        end

        try
            [g0,ii] = getgeo41_g0(ISO);
            % The CSV values are national totals, so every grid cell
            % inside a country gets that country's total (same convention
            % as MapCropburning.m).
            map(ii) = vals(krow);
        catch
            disp(['some measure of unhappiness for ' ISO])
        end
    end

    if ~any(isfinite(map(:)))
        warning('MapFAOCropBurningCSV:noData', ...
            'Skipping %s: no valid country data reached the map', ...
            variable_names{k});
        continue;
    end

    clear NSS
    NSS.caxis = [.99];
    NSS.title = sprintf('%s %d',map_titles{k},YYYY);
    NSS.units = units{k};
    NSS.filename = 'on';
    nsg(map,NSS);

    globalarray2geotiff(map, ...
        fullfile(out_dir,sprintf('%s_%d.tif',file_tags{k},YYYY)),'');
end

end

% -------------------------------------------------------------------------
function v = local_get_field(S,name)
v = [];
if ~isstruct(S)
    return;
end
if isfield(S,name)
    v = S.(name);
    return;
end

fn = fieldnames(S);
norm = @(s) lower(regexprep(char(s),'[^A-Za-z0-9]',''));
name_norm = norm(name);
for k = 1:numel(fn)
    if strcmp(norm(fn{k}),name_norm)
        v = S.(fn{k});
        return;
    end
end
end

% -------------------------------------------------------------------------
function YYYY = local_get_year(DS)
yearvals = local_numeric(local_get_field(DS,'Year'));
yearvals = yearvals(isfinite(yearvals));
if isempty(yearvals)
    YYYY = 2024;
else
    YYYY = yearvals(1);
end
end

% -------------------------------------------------------------------------
function c = local_strings(x)
if isempty(x)
    c = {};
elseif ischar(x)
    c = cellstr(x);
elseif iscell(x)
    c = cellfun(@char,x,'UniformOutput',false);
else
    c = cell(size(x));
    for k = 1:numel(x)
        c{k} = num2str(x(k));
    end
end
c = c(:).';
end

% -------------------------------------------------------------------------
function v = local_numeric(x)
if isempty(x)
    v = [];
    return;
elseif iscell(x)
    v = nan(size(x));
    for k = 1:numel(x)
        if isnumeric(x{k})
            v(k) = double(x{k});
        elseif ischar(x{k})
            v(k) = str2double(x{k});
        end
    end
else
    v = double(x);
end
v = v(:).';
end

% -------------------------------------------------------------------------
function v = local_m49(x)
% Return numeric M49 codes even if readgenericcsv gave us strings such as
% '004' or quoted values.
if isempty(x)
    v = [];
    return;
elseif iscell(x)
    v = nan(size(x));
    for k = 1:numel(x)
        if isnumeric(x{k})
            v(k) = double(x{k});
        else
            d = regexp(char(x{k}),'\d+','match','once');
            if ~isempty(d)
                v(k) = str2double(d);
            end
        end
    end
else
    v = double(x);
end
v = v(:).';
end
