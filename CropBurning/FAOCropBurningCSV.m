% script to calculate KT 
function FAOCropBurningCSV(out_dir)
YYYY=2024;

Emissions=ReturnFAOStatEmissions;


Emissions=subsetofstructureofvectors(Emissions,Emissions.Year==YYYY);
Crop_Residues=subsetofstructureofvectors(Emissions,startsWith('Crop Residues',Emissions.Item));
Burning_Residues=subsetofstructureofvectors(Emissions,startsWith('Burning - Crop residues',Emissions.Item));

AreaList=unique(Burning_Residues.Area);
clear DS
for jArea=1:numel(AreaList)

    AreaFAOName=AreaList{jArea};
    DS.FAOName{jArea}=AreaFAOName;
    idx=strcmp(AreaFAOName,Burning_Residues.Area);
    DS.FAO_M49Code{jArea}=strrep(Burning_Residues.Area_Code_M49{idx(1)},'''','');
    DS.FAO_Area_Code(jArea)=Burning_Residues.Area_Code(idx(1));
    DS.Year(jArea)=YYYY;

    Residue_Emissions = subsetofstructureofvectors(Crop_Residues,strcmp(AreaFAOName,Crop_Residues.Area));
    Burning_Emissions = subsetofstructureofvectors(Burning_Residues,strcmp(AreaFAOName,Burning_Residues.Area));
    DS.Residue_total_kt(jArea)=sum(subsetofstructureofvectors(Residue_Emissions, strcmp('Emissions (CO2eq) (AR5)', Residue_Emissions.Element)).Value, 'omit');
    DS.Burning_Residue_total_kt(jArea)=sum(subsetofstructureofvectors(Burning_Emissions, strcmp('Emissions (CO2eq) (AR5)', Burning_Emissions.Element)).Value, 'omit');

    DS.Residue_CH4_kt(jArea)=sum(subsetofstructureofvectors(Residue_Emissions, strcmp('Emissions (CH4)', Residue_Emissions.Element)).Value, 'omit');
    DS.Burning_Residue_CH4_kt(jArea)=sum(subsetofstructureofvectors(Burning_Emissions, strcmp('Emissions (CH4)', Burning_Emissions.Element)).Value, 'omit');

    DS.Residue_NO2_kt(jArea)=sum(subsetofstructureofvectors(Residue_Emissions, strcmp('Emissions (N2O)', Residue_Emissions.Element)).Value, 'omit');
    DS.Burning_Residue_NO2_kt(jArea)=sum(subsetofstructureofvectors(Burning_Emissions, strcmp('Emissions (N2O)', Burning_Emissions.Element)).Value, 'omit');
end

%sov2csv(a,filename,delimiter,startfields,excludefields,extralines,timestampflag)
sov2csv(DS,[out_dir 'AgResidue_' int2str(YYYY) '.csv'])
