% merged_card_navon_ENT_V4.m
% ENT_V4: card + Navon (new stimulus structure)order
% - Reads ENT_V4 trial list (Excel)
% - Dynamically loads navon images from:
%    targetBaseFolder / {Global,Local} / {H,T} / <image files>
% - Numeric response keys map to H/T (mapping-file OR parity)
% - Results saved with requested columns
% NOTE: Edit the path variables below if your file locations differ.

try
%% -------------------- PARTICIPANT INFO & MAPPING FILE --------------------
Prompt = {'Participant_id'}; DlgTitle = 'Participant Info';
DefInput = {'01'};
Answer = inputdlg(Prompt, DlgTitle, [1 50], DefInput);
if isempty(Answer)
    error('Experiment cancelled: no Participant_id provided.');
end
participantID = strtrim(Answer{1});
pid_num = str2double(participantID);
if isnan(pid_num)
    error('Participant ID must be numeric.');
end

% Optional mapping file (keeps backward compatibility with ENT_V3 mapping)
% If present, it should contain Participant_id and KBkey (1 or 2) columns.
mapPath = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V3\ENT_V3';
mapFile = 'ENT_V3_CB.csv';   % change or set to '' to disable
useNumericMapping = false;
KBkey_val = [];  % will be 1 or 2 if mapping found

if ~isempty(mapFile)
    mapFull = fullfile(mapPath, mapFile);
    if exist(mapFull,'file')
        try
            mapTbl = readtable(mapFull);
            % try to find participant row
            if ismember('Participant_id', mapTbl.Properties.VariableNames)
                pidCol = string(mapTbl.Participant_id);
            else
                pidCol = string(mapTbl{:,1});
            end
            pidCol_int = str2double(pidCol);
            idx = find(pidCol_int == pid_num, 1);
            if ~isempty(idx) && ismember('KBkey', mapTbl.Properties.VariableNames)
                KBkey_val = round(double(mapTbl.KBkey(idx)));
                if ismember(KBkey_val, [1 2])
                    useNumericMapping = true;
                else
                    warning('KBkey for participant invalid in mapping file. Ignoring mapping file.');
                    useNumericMapping = false;
                end
            else
                warning('Participant id not found in mapping file or KBkey missing. Falling back to parity.');
                useNumericMapping = false;
            end
        catch ME
            warning('Could not read mapping file: %s — continuing with parity rule. (%s)', mapFull, ME.message);
            useNumericMapping = false;
        end
    else
        % mapping file not found -> fallback
        useNumericMapping = false;
    end
end

KbName('UnifyKeyNames');

% Decide numeric mapping to H/T
% Priority: mapping file (if valid) -> mapping in file used
% Otherwise: parity (odd PID -> 1 = H, 2 = T; even PID -> 1 = T, 2 = H)
if useNumericMapping
    if KBkey_val == 1
        keyForH = KbName('1'); keyForT = KbName('2');
        keyH_label = '1';      keyT_label = '2';
    else
        keyForH = KbName('2'); keyForT = KbName('1');
        keyH_label = '2';      keyT_label = '1';
    end
else
    if mod(pid_num,2) == 1
        keyForH = KbName('1'); keyForT = KbName('2');
        keyH_label = '1';      keyT_label = '2';
    else
        keyForH = KbName('2'); keyForT = KbName('1');
        keyH_label = '2';      keyT_label = '1';
    end
end

% Standard keys
zKey = KbName('z'); xKey = KbName('x'); escapeKey = KbName('ESCAPE'); spaceKey = KbName('space'); enterKey = KbName('Return');

%% -------------------- PATHS / SETTINGS (EDIT IF NEEDED) --------------------
% Default trial file: the file you uploaded in this session
trialFile = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\ENT_V4_RUN1.xlsx';
% If you want to use a local path instead, uncomment and edit:
% trialFile = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\ENT_V4_NAIVELIST.xlsx';

cardFolder   = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\card stimuli\cue and number';
feedbackFolder = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\Feedback';
targetBaseFolder = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\Target_level';
resultsFolder = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\ENT_V4_RESULT';
postRatingsFolder = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\ENT_V4_RESULT\POST_RATINGS';

 % Timing (seconds)
    revealDur  = 1.000;        % total time used by reveal portion (including flip)
    flipAnimDur = 0.200;       % duration for flip animation (200 ms)
    cardAndFeedbackDur = 2.500;% total time card+feedback remain together (2500 ms) -- per your request
   
    responseWindow = 1.800;    % Navon response window after Navon offset
    iti         = 2.000;       % ITI (2000 ms)

    % Visual-angle / sizing (same as code1)
    cmToPixRatio = 1280 / 37.478;
    viewingDist_cm = 60;
    verticalVisualAngle = 12 * pi / 180;
    imageAspectRatio = 340 / 486;
   

%% -------------------- PTB SETUP --------------------
PsychDefaultSetup(2);
Screen('Preference','SkipSyncTests',1);
screens = Screen('Screens');
screenNumber = max(screens);
white = WhiteIndex(screenNumber);
black = BlackIndex(screenNumber);
[window, windowRect] = PsychImaging('OpenWindow', screenNumber, black);
[xCenter, yCenter] = RectCenter(windowRect);
ifi = Screen('GetFlipInterval', window);
Priority(MaxPriority(window));
HideCursor;
Screen('BlendFunction', window, 'GL_SRC_ALPHA', 'GL_ONE_MINUS_SRC_ALPHA');

whiteCol = [white white white];

%% -------------------- LOAD CARD IMAGES (robust) --------------------
% find card_back.* in cardFolder
cardBackNames = {'card_back.png','card_back.jpg','card_back.PNG','card_back.JPG'};
foundBack = false;
for k=1:numel(cardBackNames)
    p = fullfile(cardFolder, cardBackNames{k});
    if exist(p,'file')
        cardBackPath = p; foundBack = true; break;
    end
end
if ~foundBack, sca; error('Card back image not found in %s', cardFolder); end
cardBackImg = imread(cardBackPath);
cardBackTex = Screen('MakeTexture', window, cardBackImg);

numTex = nan(1,9);
for n = 1:9
    fname1 = fullfile(cardFolder, sprintf('num%d.png', n));
    fname2 = fullfile(cardFolder, sprintf('num%d.jpg', n));
    if exist(fname1,'file')
        img = imread(fname1);
    elseif exist(fname2,'file')
        img = imread(fname2);
    else
        sca; error('Missing number image for num%d in %s', n, cardFolder);
    end
    numTex(n) = Screen('MakeTexture', window, img);
end

%% -------------------- LOAD FEEDBACK IMAGES --------------------
fbNames = {'win','loss','neutral'}; % you used 'gain'/'loss'/'neutral' previously mapped to Predetermined_trial; we'll support both
feedbackMap = containers.Map();
for k = 1:numel(fbNames)
    candidates = {fullfile(feedbackFolder, [fbNames{k} '.png']), fullfile(feedbackFolder, [fbNames{k} '.jpg']), ...
                  fullfile(feedbackFolder, [upper(fbNames{k}) '.PNG']), fullfile(feedbackFolder, [upper(fbNames{k}) '.JPG'])};
    ffound = false;
    for c = 1:numel(candidates)
        if exist(candidates{c}, 'file')
            img = imread(candidates{c});
            feedbackMap(fbNames{k}) = struct('tex', Screen('MakeTexture', window, img), 'imgW', size(img,2), 'imgH', size(img,1));
            ffound = true; break;
        end
    end
    if ~ffound
        % We'll also try synonyms: 'gain' <-> 'win'
        if strcmp(fbNames{k}, 'win')
            alt = fullfile(feedbackFolder, 'gain.png');
            if exist(alt,'file')
                img = imread(alt);
                feedbackMap('gain') = struct('tex', Screen('MakeTexture', window, img), 'imgW', size(img,2), 'imgH', size(img,1));
                ffound = true;
            end
        end
    end
    if ~ffound
        sca; error('Feedback image %s not found in %s', fbNames{k}, feedbackFolder);
    end
end
% Normalize map keys: ensure 'gain' 'loss' 'neutral' keys exist
if ~isKey(feedbackMap,'gain') && isKey(feedbackMap,'win')
    feedbackMap('gain') = feedbackMap('win');
end

%% -------------------- READ TRIALS (ENT_V4) --------------------
if ~exist(trialFile,'file'), sca; error('Trial file not found: %s', trialFile); end
stimTable = readtable(trialFile);
% sanitize variable names (handles spaces like 'Trial no')
stimTable.Properties.VariableNames = matlab.lang.makeValidName(stimTable.Properties.VariableNames);

% canonical column names accepted: Trial_no or TrialNo -> Trial_no
if ismember('TrialNo', stimTable.Properties.VariableNames) && ~ismember('Trial_no', stimTable.Properties.VariableNames)
    stimTable.Trial_no = stimTable.TrialNo;
end

requiredCols = {'Trial_no','Feedback','Target_level','Target_letter','Distractor_letter'};
for i = 1:numel(requiredCols)
    if ~ismember(requiredCols{i}, stimTable.Properties.VariableNames)
        sca; error('Trial file missing required column (after sanitizing names): %s', requiredCols{i});
    end
end
nTrials = height(stimTable);

%% -------------------- RESULTS TABLE --------------------
results = table('Size',[nTrials,11], ...
    'VariableTypes',{'double','string','string','string','string','double','double','string','string','double','double'}, ...
    'VariableNames',{'TrialNo','Predetermined','Target_level','Target_letter','KeyPressed','RevealedNumber','GuessCorrect','FeedbackText','NavonResp','Navon_RT','NavonAcc'});

%% -------------------- INSTRUCTIONS --------------------
Screen('TextFont', window, 'Arial');
Screen('TextSize', window, 28);

if mod(pid_num, 2) == 0
    % EVEN participant ID ? 2 = H, 1 = S
    instr = ['Welcome to the card game!\n' ...
             'You will see a card with a question mark on it.\n\n' ...
             'You have to guess the number hidden behind the card.\n\n' ...
             'Press "Z" if you think the hidden number is LESS than 5.\n' ...
             'Press "X" if you think the hidden number is GREATER than 5.\n\n' ...
             'Following this, you will do a Letter Identification Task.\n\n' ...
             'Your task is to identify the SMALL letters that form a Large letter.\n\n' ...
             'Respond as quickly and accurately as possible.\n\n' ...
             'Press "1" if the small letters are T, "2" if the small letters are H.\n\n' ...
             'Press ENTER to begin.'];
else
    % ODD participant ID ? 1 = H, 2 = S
    instr = ['Welcome to the card game!\n' ...
             'You will see a card with a question mark on it.\n\n' ...
             'You have to guess the number hidden behind the card.\n\n' ...
             'Press "Z" if you think the hidden number is LESS than 5.\n' ...
             'Press "X" if you think the hidden number is GREATER than 5.\n\n' ...
             'Following this, you will do a Letter Identification Task.\n\n' ...
             'Your task is to identify the SMALL letters that form a Large letter.\n\n' ...
             'Respond as quickly and accurately as possible.\n\n' ...
             'Press "1" if the small letters are H, "2" if the small letters are T.\n\n' ...
             'Press ENTER to begin.'];
end
DrawFormattedText(window, instr, 'center', 'center', whiteCol);
Screen('Flip', window);

% Wait for ENTER
while true
    [down, ~, keyCode] = KbCheck;
    if down
        if keyCode(enterKey), break; end
        if keyCode(escapeKey), sca; return; end
    end
end
WaitSecs(0.05);

% Credit screen (same as before)
Screen('TextSize', window, 36);
Screen('TextStyle', window, 1);
creditTxt = '500 points have been credited to your wallet';
DrawFormattedText(window, creditTxt, 'center', yCenter - 40, whiteCol);
Screen('TextStyle', window, 0);
Screen('TextSize', window, 24);
subTxt = 'Press SPACE if you are ready to begin.';
DrawFormattedText(window, subTxt, 'center', yCenter + 40, whiteCol);
Screen('Flip', window);

while true
    [down, ~, keyCode] = KbCheck;
    if down
        if keyCode(spaceKey), break; end
        if keyCode(escapeKey), sca; return; end
    end
end
WaitSecs(0.05);




%% -------------------- MAIN TRIAL LOOP --------------------
postRatings = nan(1,3); % for post-run ratings if used later

for t = 1:5
    %% -------------------- Read per-trial parameters --------------------
    trialNo = stimTable.Trial_no(t);
    predTrialRaw = string(stimTable.Feedback(t));
    predTrial = lower(strtrim(predTrialRaw)); % 'gain' / 'loss' / 'neutral' (case-insensitive)
    targetLevelRaw = string(stimTable.Target_level(t)); % 'Global' or 'Local'
    targetLevel = lower(strtrim(targetLevelRaw));
    targetLetterRaw = string(stimTable.Target_letter(t)); % 'H' or 'T'
    targetLetter = upper(strtrim(targetLetterRaw));
    distractorLetterRaw = string(stimTable.Distractor_letter(t)); % 'F' or 'L'
    distractorLetter = upper(strtrim(distractorLetterRaw));
    
    %% -------------------- SHOW CARD BACK & COLLECT GUESS (up to 3000 ms) --------------------
    Screen('DrawTexture', window, cardBackTex);
    vblCue = Screen('Flip', window);
    
    responded = false;
    respKey = NaN;
    rtCard = NaN;
    responseDeadline = vblCue + 3.000;
    while GetSecs < responseDeadline
        [down, time, keyCode] = KbCheck;
        if down
            if keyCode(escapeKey), sca; return; end
            if keyCode(zKey) || keyCode(xKey)
                responded = true;
                respKey = find(keyCode,1);
                rtCard = time - vblCue;
                break;
            end
        end
    end
    
    if responded
        if respKey == zKey
            respStr = "Z";
        else
            respStr = "X";
        end
    else
        respStr = "NoResponse";
    end
    
    %% -------------------- DETERMINE REVEALED NUMBER (card outcome logic unchanged) --------------------
    if strcmpi(predTrial,'neutral')
        revealedNumber = 5;
    else
        if ~responded
            revealedNumber = randi([1 9]);
        else
            if respKey == zKey
                if strcmpi(predTrial,'gain')
                    revealedNumber = randi([1 4]);
                elseif strcmpi(predTrial,'loss')
                    revealedNumber = randi([6 9]);
                else
                    revealedNumber = randi([1 9]);
                end
            elseif respKey == xKey
                if strcmpi(predTrial,'gain')
                    revealedNumber = randi([6 9]);
                elseif strcmpi(predTrial,'loss')
                    revealedNumber = randi([1 4]);
                else
                    revealedNumber = randi([1 9]);
                end
            else
                revealedNumber = randi([1 9]);
            end
        end
    end
    
    if responded
        if respKey == zKey
            guessCorrect = ismember(revealedNumber, 1:4);
        elseif respKey == xKey
            guessCorrect = ismember(revealedNumber, 6:9);
        else
            guessCorrect = false;
        end
    else
        guessCorrect = NaN;
    end
    
      %% -------------------- Card flip animation + show revealed number + feedback overlay --------------------
    if responded
        % --- FRAME-LOCKED canonical-size flip + feedback overlay (drop-in replacement) ---
flipStart = GetSecs;

% compute frames (based on actual ifi)
nFrames = max(2, round(flipAnimDur / ifi));
halfFrames = round(nFrames/2);

% ensure cardW/cardH/cardRect exist (computed earlier)
% cardW = size(cardBackImg,2); cardH = size(cardBackImg,1); cardRect = CenterRectOnPointd([0 0 cardW cardH], xCenter, yCenter);

% feedback struct (map key may be 'gain' or 'win')
fbKey = predTrial;
if isKey(feedbackMap, fbKey)
    fbInfo = feedbackMap(fbKey);
elseif isKey(feedbackMap,'win') && strcmpi(fbKey,'gain')
    fbInfo = feedbackMap('win');
else
    sca; error('Feedback key %s not found in feedbackMap', fbKey);
end

% compute feedback destination rect (scale to ~80% card width and place above card)
fbMaxW = round(cardW * 0.8);
fbAspect = fbInfo.imgH / fbInfo.imgW;
fbW = fbMaxW;
fbH = round(fbW * fbAspect);
gapPx = round(cardH * 0.03);
% place above card: use cardRect(2) (top y) minus half height and gap
fbCenterY = cardRect(2) - (fbH / 2) - gapPx;
fbDestRect = CenterRectOnPointd([0 0 fbW fbH], xCenter, fbCenterY);

% start frame-locked flipping
vbl = Screen('Flip', window);  % baseline
% SHRINK phase (card back)
for f = 1:halfFrames
    frac = 1 - (f-1)/(halfFrames);
    w = max(2, round(cardW * frac));
    dest = CenterRectOnPointd([0 0 w cardH], xCenter, yCenter);
    Screen('FillRect', window, black);
    Screen('DrawTexture', window, cardBackTex, [], dest);
    % frame-locked flip
    vbl = Screen('Flip', window, vbl + ifi);
end

% EXPAND phase (revealed number), draw feedback after 100 ms since flipStart
for f = 1:(nFrames - halfFrames)
    frac = (f) / (nFrames - halfFrames);
    w = max(2, round(cardW * frac));
    dest = CenterRectOnPointd([0 0 w cardH], xCenter, yCenter);
    Screen('FillRect', window, black);
    Screen('DrawTexture', window, numTex(revealedNumber), [], dest);
    if GetSecs >= flipStart + 0.100
        Screen('DrawTexture', window, fbInfo.tex, [], fbDestRect);
    end
    vbl = Screen('Flip', window, vbl + ifi);
end

% FINAL stable display (single draw + single flip)
Screen('FillRect', window, black);
Screen('DrawTexture', window, numTex(revealedNumber), [], cardRect);
Screen('DrawTexture', window, fbInfo.tex, [], fbDestRect);
vblFinal = Screen('Flip', window, vbl + ifi);

% hold for the remaining requested display time
elapsedFlip = GetSecs - flipStart;
remaining = cardAndFeedbackDur - elapsedFlip;
if remaining > 0
    WaitSecs(remaining);
end


    else
        % No response screen (keeps parity with earlier)
        Screen('FillRect', window, black);
        Screen('TextSize', window, 36);
        DrawFormattedText(window, 'No response', 'center', 'center', whiteCol);
        Screen('Flip', window);
        WaitSecs(2.500);
    end
    
    %% -------------------- NAVON IMAGE LOADING & PRESENTATION (ENT_V4 dynamic) --------------------
    % Build folder and filename according to specification:
    % - Global / H  : Hf.png or Hl.png  (Target then distractor)
    % - Global / T  : Tf.png or Tl.png
    % - Local  / H  : Fh.png or Lh.png  (Distractor then target)
    % - Local  / T  : Ft.png or Lt.png
    if strcmpi(targetLevel,'global')
        tFolder = 'Global';
        tLetterFolder = upper(targetLetter); % 'H' or 'T'
        fileBase = sprintf('%s%s', upper(targetLetter), lower(distractorLetter)); % e.g. 'Hf'
        %destH = globalPix;
    elseif strcmpi(targetLevel,'local')
        tFolder = 'Local';
        tLetterFolder = upper(targetLetter);
        fileBase = sprintf('%s%s', upper(distractorLetter), lower(targetLetter)); % e.g. 'Fh'
        %destH = localPix;
    else
        sca; error('Unknown Target_level on trial %d: %s', t, char(stimTable.Target_level(t)));
    end
    
    imgFolder = fullfile(targetBaseFolder, tFolder, tLetterFolder);
    % try multiple extensions
    extensions = {'.png'};
    foundImg = false;
    for ei = 1:numel(extensions)
        imgPath = fullfile(imgFolder, [fileBase extensions{ei}]);
        if exist(imgPath,'file')
            navImg = imread(imgPath);
            navTex = Screen('MakeTexture', window, navImg);
            imgW = double(size(navImg,2));
            imgH = double(size(navImg,1));
            foundImg = true;
            break;
        end
    end
    if ~foundImg
        sca;
        error('Navon image not found for trial %d. Tried file base "%s" in folder %s with extensions %s', ...
            t, fileBase, imgFolder, strjoin(extensions,', '));
    end
    
    aspect = imgW / imgH;
    %destW = round(destH * aspect);
  destRect = CenterRectOnPointd([0 0 imgW imgH], xCenter, yCenter);

    
 %% -------------------- NAVON PRESENTATION + RESPONSE (until response) -------------------
% navTex, imgW, imgH already set above
% NAVON: scale whole Navon image to navonHeightDeg (full-image height in degrees)
navonHeightDeg = 8;
navonHpx = deg2pix(navonHeightDeg);    % desired on-screen image height in pixels
imgAspect = double(imgW) / double(imgH);  % original navon image aspect (width/height)
navonWpx = round(navonHpx * imgAspect);

% make sure the navon fits the screen (optional safety)
maxW = windowRect(3) - 40;
maxH = windowRect(4) - 40;
if navonWpx > maxW || navonHpx > maxH
    scaleFactor = min(maxW / navonWpx, maxH / navonHpx);
    navonWpx = round(navonWpx * scaleFactor);
    navonHpx = round(navonHpx * scaleFactor);
end

destRect = CenterRectOnPointd([0 0 navonWpx navonHpx], xCenter, yCenter);


% Draw & flip once (important!)
Screen('DrawTexture', window, navTex, [], destRect);
stimulusOnset = Screen('Flip', window);     % <<< must set this!

% Prepare response vars
navResp = "NoResp";
navRT   = NaN;
navAcc  = NaN;
respondedNav = false;

% Restrict keys to mapping keys + Return (safety)
% keyForH and keyForT are numeric key-codes (set earlier using mapping/parity)
RestrictKeysForKbCheck([keyForH keyForT KbName('Return')]);

% Optional safety timeout (recommended) - set to empty if you truly want infinite wait
maxWait = 12;                     % seconds safety cap (adjust or set to [] for no cap)
if isempty(maxWait)
    deadline = Inf;
else
    deadline = stimulusOnset + maxWait;
end

% Wait until one of the mapped keys is pressed (or timeout)
while GetSecs < deadline
    [keyIsDown, secs, keyCode] = KbCheck;
    if keyIsDown
        pressed = find(keyCode,1);
        % ignore Return
        if pressed == KbName('Return')
            % consume and continue
            while KbCheck, end
            continue;
        end
        % map using your keyForH / keyForT
        if pressed == keyForH
            navResp = "H";
        elseif pressed == keyForT
            navResp = "T";
        else
            % if some other key slipped through, ignore
            WaitSecs(0.002); 
            continue;
        end
        navRT = secs - stimulusOnset;
        respondedNav = true;
        break;
    end
    WaitSecs(0.002); % small pause to avoid busy-wait
end

% stop restricting keys
RestrictKeysForKbCheck([]);

% Clear Navon right after response (or after timeout)
Screen('FillRect', window, black);
Screen('Flip', window);

% If timed out, mark NoResp
if ~respondedNav
    navResp = "NoResp";
    navRT = NaN;
    navAcc = NaN;
else
    % compute accuracy using targetLetter (already defined earlier)
    navAcc = double(navResp == targetLetter);
end

% Optional: print debug to MATLAB console each trial
fprintf('Trial %d: nav image=%s    resp=%s    RT=%.3f    acc=%d\n', t, imgPath, char(navResp), double(navRT), double(navAcc));
 
    %% -------------------- ITI & SAVE TRIAL RESULTS --------------------
    % Save into results table
    results.TrialNo(t) = double(trialNo);
    results.Predetermined(t) = string(predTrial);
    results.Target_level(t) = string(targetLevel);
    results.Target_letter(t) = string(targetLetter);
    results.KeyPressed(t) = string(respStr);
    results.RevealedNumber(t) = double(revealedNumber);
    if isnan(guessCorrect)
        results.GuessCorrect(t) = NaN;
    else
        results.GuessCorrect(t) = double(guessCorrect);
    end
    results.FeedbackText(t) = string(predTrial);
    results.NavonResp(t) = string(navResp);
    results.Navon_RT(t) = double(navRT);
    results.NavonAcc(t) = double(navAcc);
    
    WaitSecs(iti);
end 

   % -------------------- END-OF-RUN RANDOM SCORE (after last trial's navon response window) ----------------        %
        % if t == 5
            % choose random integer 3...8, multiply by 10
             %r = randi([3 8]);
             %totalPoints = r * 10;
             %summaryTxt = sprintf('You have scored a total of %d points in this run.', totalPoints);
            % Screen('FillRect', window, black);
            % Screen('TextSize', window, 36);
            % DrawFormattedText(window, summaryTxt, 'center', 'center', whiteCol);
            % Screen('Flip', window);
            % WaitSecs(3.0); % display for 3 seconds

% -------- LOAD QUESTION IMAGES (NEW) --------
questionImgFolder = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\Feedback questions';

questionImgMap = containers.Map();
qNames = {'loss','gain','neutral'};

for k = 1:numel(qNames)
    imgPath = fullfile(questionImgFolder, [qNames{k} '.png']);
    if ~exist(imgPath,'file')
        error('Missing question image: %s', imgPath);
    end
    img = imread(imgPath);
    questionImgMap(qNames{k}) = struct( ...
        'tex', Screen('MakeTexture', window, img), ...
        'w', size(img,2), ...
        'h', size(img,1));
end


% --- SAFE POST-RUN RATING BLOCK ---
% (Replace your current post-run block with this)

% ensure we have sensible card geometry (independent of trial outcomes)
cardRect_ref = CenterRectOnPointd([0 0 size(cardBackImg,2) size(cardBackImg,1)], xCenter, yCenter);
cardW = cardRect_ref(3) - cardRect_ref(1) + 1;
cardH = cardRect_ref(4) - cardRect_ref(2) + 1;

% show final score (you had this already)
r = randi([3 8]); totalPoints = r * 10;
summaryTxt = sprintf('You have scored a total of %d points in this run.', totalPoints);
Screen('FillRect', window, black);
Screen('TextSize', window, 36);
DrawFormattedText(window, summaryTxt, 'center', 'center', whiteCol);
Screen('Flip', window);
WaitSecs(3.0);

% -------- LOAD QUESTION IMAGES (NEW) --------
questionImgFolder = 'C:\Users\CogEmo-Lab\Desktop\trish files\Expt codes\ENT_V4\Feedback questions';
questionImgMap = containers.Map();
qNames = {'loss','gain','neutral'};
for k = 1:numel(qNames)
    imgPath = fullfile(questionImgFolder, [qNames{k} '.png']);
    if ~exist(imgPath,'file')
        error('Missing question image: %s', imgPath);
    end
    img = imread(imgPath);
    questionImgMap(qNames{k}) = struct('tex', Screen('MakeTexture', window, img), 'w', size(img,2), 'h', size(img,1));
end

% geometry for likert (use cardW/cardH defined above)
boxW = round(cardW * 0.12);
boxH = round(boxW * 0.9);
gap = round(boxW * 1.8);
nBoxes = 9;
totalW = nBoxes*boxW + (nBoxes-1)*gap;
startX = xCenter - totalW/2 + boxW/2;
boxY = round(yCenter - cardH*0.05);
labelY = boxY + boxH + 30;
endLabelY = labelY + 60;

% precompute box rects
boxRects = zeros(4, nBoxes);
boxCentersX = zeros(1,nBoxes);
for i = 1:nBoxes
    cx = startX + (i-1)*(boxW+gap);
    boxCentersX(i) = cx;
    boxRects(:,i) = CenterRectOnPointd([0 0 boxW boxH], cx, boxY);
end

% prepare question display
fbOrder = {'gain','loss','neutral'};
ShowCursor(window);
SetMouse(xCenter, yCenter, window);

for q = 1:3
    fbKey = fbOrder{q};
    if ~isKey(feedbackMap, fbKey)
        error('feedbackMap missing key: %s', fbKey);
    end
    fbInfo = feedbackMap(fbKey);

    if ~isKey(questionImgMap, fbKey)
        error('questionImgMap missing key: %s', fbKey);
    end
    qImg = questionImgMap(fbKey);

    answered = false;
    selected = NaN;

    while ~answered
        Screen('FillRect', window, black);

        % QUESTION IMAGE (size by visual angle -> use cmToPixRatio)
        questionDeg = 20; 
        qW = round(2 * viewingDist_cm * tand(questionDeg/2) * cmToPixRatio);
        qAspect = qImg.h / qImg.w;
        qH = round(qW * qAspect);
        questionImgY = boxY - qH/2 - 60;
        qDestRect = CenterRectOnPointd([0 0 qW qH], xCenter, questionImgY);
        Screen('DrawTexture', window, qImg.tex, [], qDestRect);

        % draw boxes + labels
        for i = 1:nBoxes
            Screen('FrameRect', window, whiteCol, boxRects(:,i), 3);
            sx = boxCentersX(i);
            DrawFormattedText(window, sprintf('%d', i), sx - 10, labelY, whiteCol);
        end
        DrawFormattedText(window, 'Extremely', boxCentersX(1)-80, endLabelY, whiteCol);
        DrawFormattedText(window, 'Unpleasant', boxCentersX(1)-80, endLabelY + 40, whiteCol);
        DrawFormattedText(window, 'Extremely', boxCentersX(9)-80, endLabelY, whiteCol);
        DrawFormattedText(window, 'Pleasant', boxCentersX(9)-80, endLabelY + 40, whiteCol);

        % show on screen
        Screen('Flip', window);

        % wait for click
        buttons = [0 0 0];
        while ~any(buttons)
            [mx, my, buttons] = GetMouse(window);
            WaitSecs(0.005);
        end

        clickedIndex = NaN;
        for i = 1:nBoxes
            r = boxRects(:,i);
            if (mx >= r(1) && mx <= r(3) && my >= r(2) && my <= r(4))
                clickedIndex = i; break;
            end
        end

        if ~isfinite(clickedIndex) || isnan(clickedIndex)
            continue;
        else
            selected = clickedIndex;
            fillRect = boxRects(:,selected);
            Screen('FillRect', window, whiteCol, fillRect);
            DrawFormattedText(window, sprintf('%d', selected), boxCentersX(selected)-10, labelY, black);
            Screen('Flip', window);
            WaitSecs(0.25);
            answered = true;
        end
    end

    postRatings(q) = selected;
    WaitSecs(0.2);
end

HideCursor(window);
SetMouse(xCenter, yCenter, window);
% save postRatings as you did before...



% store the post-run ratings to a small table and save alongside main results
postTbl = table(string(participantID), postRatings(1), postRatings(2), postRatings(3), ...
    'VariableNames', {'ParticipantID','Rating_Gain','Rating_Loss','Rating_Neutral'});


if ~exist(postRatingsFolder,'dir')
    mkdir(postRatingsFolder);
end

postFile = fullfile(postRatingsFolder, ...
    sprintf('P%s_postRatings_RUN1.csv', sprintf('%02d', str2double(participantID))));

writetable(postTbl, postFile);
fprintf('Saved post-run ratings to %s\n', postFile);

% Optionally also add these 3 ratings into your main results file (single-line summary)
% (you can append this to the final results CSV or save separately - above code saves separately)


    
%% -------------------- SAVE RESULTS & CLEANUP --------------------

if ~exist(resultsFolder,'dir')
    mkdir(resultsFolder);
end
idStr = sprintf('%02d', pid_num);
filename = fullfile(resultsFolder, sprintf('P%s_ENT_V4_results_RUN1.csv', idStr));
writetable(results, filename);
fprintf('Saved results to %s\n', filename);


%% -------------------- FINAL SCREEN --------------------
Screen('FillRect', window, black);
Screen('TextSize', window, 36);
DrawFormattedText(window, 'Task complete. Thank you!', 'center', 'center', whiteCol);
Screen('Flip', window);
WaitSecs(1.0);

sca; 

 catch ME
    try
        sca; 
    catch
    end
    rethrow(ME);
 end
