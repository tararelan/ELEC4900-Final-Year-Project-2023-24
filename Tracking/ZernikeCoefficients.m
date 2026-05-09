function [A20, A40, A1_1, A2_2, A11, A00, A22, A3_1, A31, cell, Icropped] = displayValidFrame(trappedCells, id, filename)
    reader = VideoReader(filename); % Create a VideoReader object to read the video file
    cell = trappedCells([trappedCells(:).id] == id); % Select the cell with the specified ID
    cell.validFrame = logical(cell.validFrame); % Convert validFrame to a logical array
    validBbox = cell.bbox(cell.validFrame, :); % Extract the bounding boxes for valid frames
    validFrame = cell.startFrame:cell.startFrame + length(cell.validFrame) - 1; % Compute the frame numbers for valid frames
    validFrame = validFrame(cell.validFrame); % Select the frame numbers for valid frames
    A20=[]; A40=[]; A1_1=[]; A2_2=[]; A11=[]; A00 = []; A22 = []; A3_1 = []; A31 = []; % Initialize the variables
    for i = 1:size(validBbox, 1)
        frame = read(reader, validFrame(i)); % Read the current frame from the video file
        Icropped = rgb2gray(imcrop(frame, [validBbox(i,1)-10, validBbox(i,2)-10, validBbox(i,3)+20, validBbox(i,4)+20])); % Crop the frame using the bounding box
        Icropped = fftdenoise(Icropped); % Apply denoising using FFT
        Icropped = double(Icropped)./255; % Convert the image to double and normalize it
        Icropped = 1 - Icropped; % Invert the image
        Icropped = elliptical_crop(Icropped, 1); % Perform an elliptical crop
        
        % Compute Zernike moments for different orders and append them to the respective variables
        A20 = cat(1, A20, zernike_moments(double(Icropped), [2, 0]));
        A40 = cat(1, A40, zernike_moments(double(Icropped), [4, 0]));
        A1_1 = cat(1, A1_1, zernike_moments(double(Icropped), [1, -1]));
        A2_2 = cat(1, A2_2, zernike_moments(double(Icropped), [2, -2]));
        A11 = cat(1, A11, zernike_moments(double(Icropped), [1, 1]));
        A00 = cat(1, A00, zernike_moments(double(Icropped), [0, 0]));
        A22 = cat(1, A22, zernike_moments(double(Icropped), [2, 2]));
        A3_1 = cat(1, A3_1, zernike_moments(double(Icropped), [3, -1]));
        A31 = cat(1, A31, zernike_moments(double(Icropped), [3, 1]));
        
        if i == 30
            figure(3);
            imshow(Icropped); % Display the cropped image for the 30th frame
        end
    end

    % Function to denoise the image using FFT
    function outim = fftdenoise(inputim)
        FFT = fft2(inputim);
        
        FS = abs(fftshift(FFT));
        [h,w] = size(FS);
        FS(1:uint8(h/2) - 6, :) = 0;
        FS(uint8(h/2)+6:1, :) = 0;
        FS(:, 1:uint8(w/2)-6) = 0;
        FS(:, uint8(w/2)+6:w) = 0;
        
        aaa = ifftshift(FS);
        bbb = aaa.*cos(angle(FFT)) + aaa.*sin(angle(FFT)).*1i;
        fr = abs(ifft2(bbb));
        outim = im2uint8(mat2gray(fr));
    end
end