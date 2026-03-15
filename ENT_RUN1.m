%% Navon Task with Emotional Primes (Adapted for ENT_RUN5.xlsx)
% Expects Excel with columns: TrialNo, Emotion, Congruency, Local_letter, IDNo, FixCross (ms)
% Timing: Prime 150 ms, Blank 50 ms, Navon 200 ms, Response window 1800 ms (after Navon), ITI 2000 ms.
% Local letter visual angle: 0.4 deg, Global letter visual angle: 3.2 deg.
% Keys: 'h' and 's' (case-insensitive)

clear all; close all; sca;
PsychDefaultSetup(2);
Screen('Preference','SkipSyncTests',1);  % remove for real lab runs

%% ------------ EDIT PATHS HERE ------------
trialFile   = 'C:\Users\EmoCogLab\Desktop\Users\Trishita\ENT\ENT_RUN1.csv';          % path to your CSV
primesRoot  = 'C:\Users\EmoCogLab\Desktop\Users\Trishita\ENT\ENT_primes\SET 1';     % root folder for prime images
navonFolder = 'C:\Users\EmoCogLab\Desktop\Users\Trishita\ENT\final global and local image'; % <<-- put your navon images here
resultsFolder= 'C:\Users\EmoCogLab\Desktop\Users\Trishita\ENT\ENT_RUN1_result';     % where results will be saved


%% ---------- SCREEN SETUP ----------
screens = Screen('Screens');
screenNumber = max(screens);
white = WhiteIndex(screenNumber);
black = BlackIndex(screenNumber);
[window, windowRect] = PsychImaging('OpenWindow', screenNumber, black);
[xCenter, yCenter] = RectCenter(windowRect);
HideCursor;

% Viewing geometry
viewingDist_cm = 60;  % fixed viewing distance
displayInfo = Screen('DisplaySize', screenNumber); % [width_mm, height_mm]
screenWidth_cm = displayInfo(1) / 10;
screenResX = double(windowRect(3) - windowRect(1));
pixPerCm = screenResX / screenWidth_cm;

deg2pix = @(deg) round(2 * viewingDist_cm * tand(deg/2) * pixPerCm);

%% ---------- TIMINGS (s) ----------
timing.primeDuration    = 0.500;   % 200 ms
timing.postPrimeBlank   = 0.050;   % 50 ms
timing.stimulusDuration = 0.200;   % 200 ms (Navon)
timing.responseWindow   = 1.800;   % 1800 ms after Navon offset
timing.iti              = 2.000;   % 2000 ms

%% ---------- Correct pixel-size calculation for specified visual angles ----------
% Use actual screen pixels/cm (your script already computed pixPerCm earlier).
% If you don't have that variable, compute it as below from your screen info:
% screenResX = windowRect(3) - windowRect(1);    % horizontal pixels
% screenWidth_cm = displayInfo(1) / 10;         % displayInfo from Screen('DisplaySize')
% pixPerCm = screenResX / screenWidth_cm;

viewingDist_cm = 60;             % participant distance (cm)

% convert viewing distance to pixels
Dpix = viewingDist_cm * pixPerCm;    % distance in pixels

% desired visual angles (degrees)
globalDeg = 6.0;    % global letter full vertical angle in degrees
localDeg  = 0.5;    % local letter full vertical angle in degrees

% convert to pixels (correct formula uses half-angle)
globalPix = round( 2 * Dpix * tand(globalDeg / 2) );   % vertical diameter in pixels for global
localPix  = round( 2 * Dpix * tand(localDeg  / 2) );   % vertical size in pixels for local

% ---------- Simplified sizing: prime size = global visual-angle size ----------
% Keep local tile size variables for Navon generation (unchanged Navon code expects these)
cellSizeH = localPix;                      % local tile height in px (for makeNavonTexture)
cellSizeW = max(4, round(cellSizeH * 0.65));% local tile width in px

% Prime display square (side in pixels) that corresponds to the global visual angle
primeSidePx = max(1, globalPix);

fprintf('primeSidePx = %d px (=> approx %.2f cm at %.1f px/cm)\n', primeSidePx, primeSidePx / pixPerCm, pixPerCm);
fprintf('This corresponds to globalDeg = %.2f deg -> globalPix target = %d px\n', globalDeg, globalPix);

primeRect = CenterRectOnPointd([0 0 primeSidePx primeSidePx], xCenter, yCenter);


%% ---------- READ TRIALS ----------
if ~exist(trialFile,'file'), sca; error('Trial file not found: %s', trialFile); end
stimTable = readtable(trialFile);
nTrials = height(stimTable);


%% Preload prime images
% Images organized under primes/set1/{P1,P2,N1,N2,NE1,NE2}/{1.jpg,...,6.jpg}
primesRoot    = 'C:\Users\EmoCogLab\Desktop\Users\Trishita\ENT\ENT_primes\SET 1';

primeTextures = zeros(1,nTrials);

for t = 1:nTrials
    emo  = stimTable.Emotion{t};        % 'Positive','Negative','Neutral'
    cong = stimTable.Congruency{t};     % 'Congruent','Incongruent'
    id   = stimTable.IDNo(t);           % Image index 1-6 
    % Determine subfolder based on emotion & congruency 
   % Use emotion prefix (P/N/NE) and congruency (1 for congruent, 2 for incongruent)
if strcmp(emo,'Neutral')
  prefix = 'NE';
else
  prefix = upper(emo(1));     % 'P' for Positive, 'N' for Negative
end
if strcmp(cong,'Congruent')
  suffix = '1';
else
  suffix = '2';
end
sub = [prefix suffix];         % yields 'P1','P2','N1','N2','NE1','NE2'


    imgPath = fullfile(primesRoot,sub,sprintf('%d.jpg',id));
    if ~exist(imgPath,'file'), error('Missing file: %s',imgPath); end
    img = imread(imgPath);
    primeTextures(t) = Screen('MakeTexture',window,img);  % Convert to texture
end

%% ---------- PRELOAD NAVON IMAGES (four combos) ----------
% Accept multiple extensions and capitalization variants
navonTextures = containers.Map();
letters = {'H','S'};
for g = 1:2
    for l = 1:2
        G = letters{g};
        L = letters{l};
        key = sprintf('%s%s',G,L); % e.g. 'Ss'
        % build candidate filename variants
        candidates = {sprintf('%s%s.png',G,L), sprintf('%s%s.jpg',G,L), ...
                      sprintf('%s%s.PNG',G,L), sprintf('%s%s.JPG',G,L), ...
                      sprintf('%s%s',lower(G),lower(L)), sprintf('%s%s.png',lower(G),lower(L))};
        found = false;
        for c = 1:numel(candidates)
            candidate = fullfile(navonFolder, candidates{c});
            if exist(candidate,'file')
                img = imread(candidate);
                tex = Screen('MakeTexture', window, img);
                navonTextures(key) = struct('tex',tex,'imgW',size(img,2),'imgH',size(img,1));
                found = true;
                break;
            end
        end
        if ~found
            % try also patterns 'G_L.png' or 'G-L.png' as a last resort
            extraCandidates = {fullfile(navonFolder, sprintf('%s_%s.png',G,L)), fullfile(navonFolder, sprintf('%s-%s.png',G,L))};
            for ec=1:numel(extraCandidates)
                if exist(extraCandidates{ec},'file')
                    img = imread(extraCandidates{ec});
                    tex = Screen('MakeTexture', window, img);
                    navonTextures(key) = struct('tex',tex,'imgW',size(img,2),'imgH',size(img,1));
                    found = true; break;
                end
            end
        end
        if ~found
            sca;
            error('Navon image not found for key %s. Expected files like %s.png or %s.jpg inside "%s".', key, key, key, navonFolder);
        end
    end
end
fprintf('Loaded Navon image textures from %s\n', navonFolder);


%% ---------- RESULTS TABLE ----------
results = table('Size',[nTrials,8], ...
    'VariableTypes',{'double','string','string','string','string','string','double','double'}, ...
    'VariableNames',{'TrialNo','Local','Global','Emotion','Congruency','CorrectResp','RT','Accuracy'});

%% ---------- KEYS ----------
KbName('UnifyKeyNames');
hKey = KbName('h'); sKey = KbName('s'); escapeKey = KbName('ESCAPE');
spaceKey = KbName('space');

%% ---------- INSTRUCTIONS ----------
instr = ['You will perform a letter identification task.\n\n' ...
         'Your task is to identify the SMALL letters that form a Large letter.\n\n' ...
         'Press "H" if the SMALL letters are H.\n\n'...
         'Press "S" if the SMALL letters are S.\n\n' ...
         'Respond as quickly and accurately as possible.\n\n'...
         'Press SPACE to begin.'];

Screen('TextFont', window, 'Arial');     % (optional) set the font
Screen('TextSize', window, 28); 
DrawFormattedText(window, instr, 'center', 'center', white);
Screen('Flip', window);
while true
    [kdown, ~, keyCode] = KbCheck;
    if kdown && keyCode(spaceKey), break; end
end

%% ---------- MAIN TRIAL LOOP ----------
for t = 1:nTrials
    TrialNo = stimTable.TrialNo(t);
    fixTime = stimTable.FixCross(t) / 1000;  % convert ms->s
    localLetter = upper(strtrim(string(stimTable.Local_letter{t})));
    cong = string(stimTable.Congruency{t});
    emo = stimTable.Emotion{t};

    % determine global letter
    if strcmpi(cong,'Congruent')
        globalLetter = localLetter;
    else
        if localLetter == "H", globalLetter = "S"; else globalLetter = "H"; end
    end

    % --- Fixation ---
    fixCrossDeg = 1.0;
    fixArmPix = round(deg2pix(fixCrossDeg/2));
    lineWidthPix = max(1, round(deg2pix(0.1)));

    xCoords = [-fixArmPix fixArmPix 0 0];
    yCoords = [0 0 -fixArmPix fixArmPix];
    allCoords = [xCoords; yCoords];

    Screen('DrawLines', window, allCoords, lineWidthPix, white, [xCenter yCenter]);
    Screen('Flip', window);
    WaitSecs(fixTime);

   % --- Draw prime scaled to match Navon grid area (cover the Navon area) ---
texPrime = primeTextures(t);
if texPrime == 0, sca; error('Missing prime texture at trial %d', t); end

% Option A: scale prime to *cover* the square (preserve aspect ratio, may crop)
[imgW, imgH] = Screen('WindowSize', texPrime);
side = primeSidePx;  % side in px that corresponds to 4 deg
scale = max(side / imgW, side / imgH);    % scale so the image covers the square
drawW = round(imgW * scale);
drawH = round(imgH * scale);
destRectPrime = CenterRectOnPointd([0 0 drawW drawH], xCenter, yCenter);
Screen('DrawTexture', window, texPrime, [], destRectPrime);
Screen('Flip', window);
WaitSecs(timing.primeDuration);



    % --- blank ---
    Screen('FillRect', window, black);
    Screen('Flip', window);
    WaitSecs(timing.postPrimeBlank);

 % --- Present Navon image loaded from file ---
    key = sprintf('%s%s', globalLetter, localLetter);  % e.g. 'Ss' if global S, local S
    if ~isKey(navonTextures, key)
        sca; error('Navon texture for key %s not found (internal).', key);
    end
    N = navonTextures(key);
    navTex = N.tex;
    % preserve image aspect ratio, make the *vertical* size equal to globalPix
    imgW = double(N.imgW); imgH = double(N.imgH);
    aspect = imgW / imgH;
    destH = globalPix;
    destW = round(destH * aspect);
    destRect = CenterRectOnPointd([0 0 destW destH], xCenter, yCenter);

    Screen('DrawTexture', window, navTex, [], destRect);
    stimulusOnset = Screen('Flip', window);  % navon onset
    WaitSecs(timing.stimulusDuration);

    % clear (navon removed), but response window continues
    Screen('FillRect', window, black);
    Screen('Flip', window);

    % --- Response collection (allow timing.responseWindow after navon offset) ---
    responded = false; respKey = NaN; rt = NaN;
    maxEnd = stimulusOnset + timing.stimulusDuration + timing.responseWindow;
    while GetSecs < maxEnd
        [down, time, keyCode] = KbCheck;
        if down
            if keyCode(escapeKey), sca; return; end
            if keyCode(hKey) || keyCode(sKey)
                respKey = find(keyCode,1);
                rt = time - stimulusOnset; % RT from navon onset
                responded = true;
                break;
            end
        end
    end

    % accuracy
    if localLetter == "H", correctKey = hKey; correctName = 'H'; else correctKey = sKey; correctName = 'S'; end
    if responded
        acc = (respKey == correctKey);
    else
        acc = 0; rt = NaN;
    end

    % store
    results.TrialNo(t) = TrialNo;
    results.Local(t) = localLetter;
    results.Global(t) = globalLetter;
    results.Congruency(t) = cong;
    results.Emotion(t) = string(emo);
    results.CorrectResp(t) = correctName;
    results.RT(t) = rt;
    results.Accuracy(t) = acc;

    % --- ITI ---
    Screen('FillRect', window, black);
    Screen('Flip', window);
    WaitSecs(timing.iti);
end

%% ---------- END ----------
DrawFormattedText(window, 'Task complete. Thank you!', 'center', 'center', white);
Screen('Flip', window); WaitSecs(1.0);

sca;

% save
if ~exist(resultsFolder,'dir'), mkdir(resultsFolder); end
prompt = {'Enter participant ID number:'};
dlgtitle = 'Participant Info';
definput = {'01'};
answer = inputdlg(prompt, dlgtitle, [1 50], definput);
if isempty(answer), disp('Cancelled saving.'); return; end
participantID = str2double(answer{1});
idStr = sprintf('P%02d', participantID);
filename = fullfile(resultsFolder, sprintf('%s_results.csv', idStr));
writetable(results, filename);
fprintf('Saved results to %s\n', filename);
