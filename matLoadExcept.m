function success=matLoadExcept(fileID,excludeVariables)

% matLoadExcept(fileID,excludeVariables)
%
% Loads variables to the calling workspace. Arguments specify
% the file name or open file ID and a cell array of strings of the
% variables to exclude from loading.
%
% Returns 0 unless the file format appeared corrupted (or not Version 4 .mat file)
%
% BUGS: SEE matGetVariables for significant limitations.
%
% by cPbL@alum.mit.edu and Robert M Barrington Leigh, 2000 August 23


success=0;

if ~exist('fileID','var') | isempty(fileID)% FOR DEBUGGING
   [filename,pathname] = uigetfile('.mat', 'Choose a .mat file to open');
   fileID=[ pathname filename];
end%if

varNames=matGetVarInfo(fileID);

if ~iscell(varNames) & isnan(varNames)
   disp('Cannot read non version 4 .mat file.')
   success=-1;
   return;
end%if


getVariables=setdiff(varNames,excludeVariables)';
for i=1:length(getVariables)
   assignin('caller',getVariables{i},matGetVariable(fileID,getVariables{i}))
end%for i


