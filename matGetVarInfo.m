function [varNames,varTypes,dataOffsets,varDimensions]=matGetVarInfo(fileID);


%function [varNames,varTypes,dataOffsets,varDimensions]=matGetVarInfo(fileID);
%
% Reads a .mat file and returns the names of the variables contained within.
%  Can also return the variables types (cell array), byte offsets in the .mat file
%  for the data for each variable, and the row X cols dimensions of each variable.
%
% BUGS:-  Can only deal with 5 types of MATLAB variable, and only those
%           with 0, 1, or 2 dimensions.
%      -  Does matlab always save with the same machineformat? Machine format not yet fixed.
%      -  DOES NOT DEAL WITH COMPLEX NUMBERS YET
%
% by cPbL@alum.mit.edu and Robert M Barrington Leigh, 2000 August 23

% OPTIONAL FORMS FOR FIRST ARGUMENT
if ~exist('fileID','var') | isempty(fileID)% FOR DEBUGGING
      [filename,pathname] = uigetfile('.mat', 'Choose a .mat file to open');
      fileID=[ pathname filename]
end%if
if ischar(fileID)
   fid=fopen(fileID,'r','ieee-le'); % Need to fix machine format
else
   fid=fileID;
end%if

% INITIALIZATION OF VARIABLES
nVars=0;

% BEGIN MAJOR LOOP OVER ALL EXISTING VARIABLES IN FILE
while (~feof(fid))
   nVars=nVars+1;
   
   [varName,varType,varRows,varCols,varImag,varSize]=matReadHeader(fid);
   if isnan(varName) % .MAT file format is bad -- maybe it is not v4.
      varNames=NaN;
      disp('Can''t get file information for non version-4 .mat file.');
      return;
      end%if
   if varName==-1 % EOF HAS OCCURRED
      break;  
   end%if
   varNames{nVars}=varName;   
   varOffsets(nVars)=ftell(fid);
   varDimensions(nVars,:)=[varRows varCols];
   varTypes{nVars}=varType;
   % SKIP OVER THE DATA FOR THIS VARIABLE:
   fseek(fid,varSize*varRows*varCols,'cof');
  
end%while LOOP OVER EXISTING VARIABLES

if ischar(fileID)
   fclose(fid);
end%if


