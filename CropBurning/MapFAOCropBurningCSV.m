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
% This uses the pd-create-maps vector path (via MakeAlexStyleFigs) rather
% than getgeo41_g0.  The AgResidue CSV is converted to an ISO-keyed CSV;
% Python then joins it to the GADM country polygons and draws the maps.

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
YYYY = DS.Year(1);

if nargin < 2 || isempty(out_dir)
    out_dir = sprintf('CropBurningMaps_%d',YYYY);
end
if ~exist(out_dir,'dir')
    mkdir(out_dir);
end

thisdir = fileparts(mfilename('fullpath'));

% Country name/code table used by the other CropBurning codes.
countrynames = readgenericcsv( ...
    fullfile(thisdir,'inputdatafiles','countrynames.txt'),1,tab,1);

ISOlist = countrynames.ISO_alpha3_code;
M49list = countrynames.M49_code;
csv_m49 = DS.FAO_M49Code;
n_csv = numel(csv_m49);
n_iso = numel(ISOlist);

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

% Build one value per ISO/country.
iso_values = nan(n_iso,numel(variable_names));
have_variable = false(1,numel(variable_names));

for k = 1:numel(variable_names)
    if ~isfield(DS,variable_names{k})
        warning('MapFAOCropBurningCSV:missingField', ...
            'Skipping %s: field not found',variable_names{k});
        continue;
    end
    vals = DS.(variable_names{k});
    if numel(vals) < n_csv
        warning('MapFAOCropBurningCSV:wrongLength', ...
            'Skipping %s: wrong length',variable_names{k});
        continue;
    end
    have_variable(k) = true;

    for j = 1:n_iso
        M49 = M49list(j);
        krow = find(csv_m49 == M49,1);
        if ~isempty(krow) && isfinite(vals(krow))
            iso_values(j,k) = vals(krow);
        end
    end
end

if ~any(have_variable)
    error('MapFAOCropBurningCSV:noFields', ...
        'None of the expected response fields were found in %s',csvfile);
end

% Python maps by ISO, so write a simple ISO-keyed CSV for it.
T = table(ISOlist(:),'VariableNames',{'ISO'});
for k = find(have_variable)
    T.(variable_names{k}) = iso_values(:,k);
end
iso_csvfile = fullfile(out_dir,sprintf('AgResidue_%d_ISO.csv',YYYY));
writetable(T,iso_csvfile);
fprintf('Wrote %s\n',iso_csvfile);


% THIS SHOULD PROBABLY BE REPLACED WITH SOMETHING MORE INTERESTING
cmap_hex = { ...
    '#ffffff','#ffeae2','#ffd5c5','#ffc1ab','#ffac92', ...
    '#ff9677','#ff7e56','#ff623e','#ff4323','#ff0000'};

for k = find(have_variable)
    vals = iso_values(:,k);
    finite = isfinite(vals);
    if ~any(finite)
        warning('MapFAOCropBurningCSV:noData', ...
            'Skipping %s: no valid country data',variable_names{k});
        continue;
    end

    vmax = max(vals(finite));
    if ~isfinite(vmax) || vmax <= 0
        vmax = 1;
    end

    PS = struct;
    PS.MAPS_DIR = out_dir;
    PS.map_filename = sprintf('%s_%d',file_tags{k},YYYY);
    PS.cmap_string = cmap_hex;
    PS.data_min = 0;
    PS.data_max = vmax;
    PS.data_center = '0';
    PS.cbar_title = sprintf('%s %d',map_titles{k},YYYY);
    PS.extend_cbar = 'max';
    PS.input_csv_filename = iso_csvfile;
    PS.plotdatacolumn = variable_names{k};
    PS.DPI = '600';

    fprintf('Mapping %s...\n',variable_names{k});
    MakeAlexStyleFigs(iso_csvfile,PS);
end

end
