% script to calculate KT 
function FAOCropBurningCSV(out_dir)
YYYY=2024;

Emissions=ReturnFAOStatEmissions;


Emissions=subsetofstructureofvectors(Emissions,Emissions.Year==YYYY);

% This set has 2 sources, one of which (UNFCCC) is always null
Emissions=subsetofstructureofvectors(Emissions,strcmp(Emissions.Source, 'FAO TIER 1'));


Crop_Residues=subsetofstructureofvectors(Emissions,strcmp('Crop Residues',Emissions.Item));
Burning_Residues=subsetofstructureofvectors(Emissions,strcmp('Burning - Crop residues',Emissions.Item));

AreaList=unique(Burning_Residues.Area);
clear DS
for jArea=1:numel(AreaList)

    AreaFAOName=AreaList{jArea};
    DS.FAOName{jArea}=AreaFAOName;

    idx = find(strcmp(AreaFAOName, Burning_Residues.Area), 1);

    DS.FAO_M49Code{jArea}   = strrep(Burning_Residues.Area_Code_M49{idx}, '''', '');
    DS.FAO_Area_Code(jArea) = Burning_Residues.Area_Code(idx);
    DS.Year(jArea)=YYYY;

    Residue_Emissions = subsetofstructureofvectors(Crop_Residues,strcmp(AreaFAOName,Crop_Residues.Area));
    Burning_Emissions = subsetofstructureofvectors(Burning_Residues,strcmp(AreaFAOName,Burning_Residues.Area));

    
    DS.Residue_total_kt(jArea) = value_or_nan(subsetofstructureofvectors(Residue_Emissions, strcmp('Emissions (CO2eq) (AR5)', Residue_Emissions.Element)).Value);
    DS.Burning_Residue_total_kt(jArea) = value_or_nan(subsetofstructureofvectors(Burning_Emissions, strcmp('Emissions (CO2eq) (AR5)', Burning_Emissions.Element)).Value);

    
    % Resiude (non-burning) has no methane emissions allegedly
    %DS.Residue_CH4_kt(jArea) = value_or_nan(subsetofstructureofvectors(Residue_Emissions, strcmp('Emissions (CH4)', Residue_Emissions.Element)).Value);
    DS.Burning_Residue_CH4_kt(jArea)= value_or_nan(subsetofstructureofvectors(Burning_Emissions, strcmp('Emissions (CH4)', Burning_Emissions.Element)).Value);

    DS.Residue_NO2_kt(jArea) = value_or_nan(subsetofstructureofvectors(Residue_Emissions, strcmp('Emissions (N2O)', Residue_Emissions.Element)).Value);
    DS.Burning_Residue_NO2_kt(jArea) = value_or_nan(subsetofstructureofvectors(Burning_Emissions, strcmp('Emissions (N2O)', Burning_Emissions.Element)).Value);
end

%sov2csv(a,filename,delimiter,startfields,excludefields,extralines,timestampflag)
disp(strcat(out_dir, '/AgResidue_', int2str(YYYY), '.csv'))
sov2csv(DS,strcat(out_dir, '/AgResidue_', int2str(YYYY), '.csv'))

end
function out=value_or_nan(value)

    if isempty(value)
        out=nan;
    else
        out=value;
    end
end