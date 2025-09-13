# NoiseMeter iOS App - Device Testing Guide

## Prerequisites

### 1. Development Environment
- **macOS** (required for iOS development)
- **Xcode 15.0+** installed from Mac App Store
- **iOS device** running iOS 15.0+ 
- **Lightning/USB-C cable** to connect device to Mac

### 2. Apple Developer Account (Required for Device Testing)
- **Free Apple ID**: Allows testing on your own devices for 7 days
- **Paid Developer Account** ($99/year): Required for App Store distribution
- Sign up at: https://developer.apple.com

## Step-by-Step Device Testing Setup

### Step 1: Configure Xcode with Apple ID

1. **Open Xcode**
2. **Go to Xcode > Preferences > Accounts**
3. **Click the "+" button** and select "Apple ID"
4. **Sign in** with your Apple ID credentials
5. **Select your team** (Personal Team for free accounts)

### Step 2: Connect and Trust Your Device

1. **Connect your iPhone** to your Mac with cable
2. **Unlock your iPhone** and tap "Trust This Computer" if prompted
3. **Enter your iPhone passcode** when requested
4. In Xcode, go to **Window > Devices and Simulators**
5. **Verify your device appears** in the left sidebar

### Step 3: Configure Project for Device Testing

1. **Open the NoiseMeter project** in Xcode:
   ```bash
   cd /Users/yash/code/projects/noisemeter/noisemeter
   open noisemeter.xcodeproj
   ```

2. **Select the project** in the navigator (top-level "noisemeter")

3. **Select the "noisemeter" target** under "TARGETS"

4. **Go to "Signing & Capabilities" tab**

5. **Configure signing**:
   - Check "Automatically manage signing"
   - Select your **Team** (Personal Team or your Developer Team)
   - Xcode will automatically generate a **Bundle Identifier** like `com.yourname.noisemeter`

### Step 4: Build and Install on Device

1. **Select your device** as the build destination:
   - In the toolbar, click the device/simulator selector
   - Choose your connected iPhone

2. **Build and run**:
   - Press **⌘ + R** (Cmd + R)
   - Or click the **Play button** in the toolbar

3. **Wait for build and installation** (may take 2-5 minutes first time)

### Step 5: Trust the Developer on Device

1. **On your iPhone**, the app will install but may not launch immediately
2. **Go to Settings > General > VPN & Device Management**
3. **Find your Apple ID** under "Developer App"
4. **Tap your Apple ID** and then **"Trust [Your Apple ID]"**
5. **Tap "Trust"** in the confirmation dialog

### Step 6: Launch and Test the App

1. **Find the NoiseMeter app** on your iPhone home screen
2. **Tap to launch** the app
3. **Grant microphone permission** when prompted
4. **Grant location permission** when prompted (for location-based features)
5. **Grant notification permission** when prompted (for noise alerts)

## Testing Checklist

### 🎤 Core Audio Features
- [ ] **Microphone Permission**: App requests and receives permission
- [ ] **Real-time dB Reading**: Numbers update as you make noise
- [ ] **Start/Stop Recording**: Buttons work and change state
- [ ] **Audio Privacy**: Verify no audio files saved (tap Privacy button)

### 📊 Health Impact Features  
- [ ] **Health Cards Display**: Hearing, Heart Risk, Life Impact cards appear
- [ ] **Health Detail View**: Tap "Details" to see comprehensive explanations
- [ ] **Risk Calculations**: Values change based on dB level
- [ ] **Color Coding**: Cards change color based on risk (green → red)

### 🌍 Location & Sync Features
- [ ] **Location Permission**: App requests location access
- [ ] **Sync Settings**: Navigate to sync settings page
- [ ] **Metadata Collection**: App saves noise data without audio

### 🔔 Notification Features
- [ ] **Notification Permission**: App requests notification access
- [ ] **Danger Alerts**: Test with loud noises (85dB+)

### 📱 UI/UX Testing
- [ ] **Screen Adaptation**: Works on different iPhone sizes
- [ ] **Button Positioning**: Bottom icons don't overlap content
- [ ] **Smooth Readings**: dB values stabilize and don't fluctuate wildly
- [ ] **Navigation**: All screens and transitions work smoothly

## Common Issues & Solutions

### ❌ "Failed to install app" Error
**Cause**: Provisioning profile or signing issues
**Solution**: 
1. Check internet connection
2. Verify Apple ID is signed in to Xcode
3. Try changing Bundle Identifier in project settings
4. Clean build folder (Product > Clean Build Folder)

### ❌ "Untrusted Developer" Message
**Cause**: Haven't trusted the developer certificate on device
**Solution**: Follow Step 5 above - trust your Apple ID in device settings

### ❌ App Crashes on Launch
**Cause**: Missing permissions or iOS version compatibility
**Solution**:
1. Check Console in Xcode for crash logs
2. Verify iPhone is running iOS 15.0+
3. Grant all requested permissions

### ❌ Microphone Not Working
**Cause**: Permission denied or privacy settings
**Solution**:
1. Go to iPhone Settings > Privacy & Security > Microphone
2. Find NoiseMeter and enable microphone access
3. Restart the app

### ❌ "Device not found" in Xcode
**Cause**: Device connection or trust issues
**Solution**:
1. Disconnect and reconnect cable
2. Restart both iPhone and Mac
3. Ensure "Trust This Computer" was selected

## Advanced Testing Scenarios

### Real-World Noise Testing
1. **Quiet Environment** (library, bedroom): ~30-40dB
2. **Normal Conversation**: ~50-60dB  
3. **Busy Street**: ~70-80dB
4. **Construction Site**: ~85-95dB
5. **Rock Concert/Club**: ~100-110dB

### Health Impact Validation
- **Test different noise levels** and verify health calculations update
- **Check age-based risk factors** in detailed view
- **Verify NIOSH safe exposure times** are accurate

### Performance Testing  
- **Extended Usage**: Leave app running for 30+ minutes
- **Memory Usage**: Monitor in Xcode's Debug navigator
- **Battery Impact**: Check battery usage in iPhone settings
- **Background Behavior**: Test when app goes to background

## Debugging Tools

### Xcode Console
- **View real-time logs** from your device
- **Check for errors** and warnings
- **Monitor performance** metrics

### Device Console
```bash
# View device logs on Mac
xcrun devicectl list devices
xcrun devicectl log stream --device [DEVICE_ID]
```

### Privacy Verification
- Use the **"Privacy" button** in app to verify no audio files
- Check iPhone Storage settings for app data usage

## Distribution Options

### TestFlight (Recommended for Beta Testing)
1. **Upload build** to App Store Connect
2. **Invite testers** via email
3. **No cable required** - install over-the-air
4. **90-day testing period**

### Ad Hoc Distribution
1. **Register device UDIDs** in Developer Portal
2. **Create Ad Hoc provisioning profile**
3. **Build with distribution certificate**
4. **Install via cable or wireless**

## Next Steps After Testing

1. **Document any bugs** or issues found
2. **Test on multiple device sizes** (iPhone SE, Pro Max, etc.)
3. **Consider TestFlight** for broader testing
4. **Prepare for App Store submission** if satisfied with testing

---

## Support

If you encounter issues during device testing:
1. **Check this guide** for common solutions
2. **Review Xcode console** for error messages  
3. **Verify all prerequisites** are met
4. **Try testing on iOS Simulator** first for basic functionality

The app includes comprehensive privacy protections and follows iOS development best practices for audio processing and health data handling.