# NoiseMeter iOS App 🎵

A privacy-first noise pollution monitoring app for iOS that converts abstract decibel readings into concrete health impacts for users in India.

## 📱 Screenshots

<div align="center">

### Real-Time Noise Monitoring Interface
<img width="300" alt="NoiseMeter Main Interface" src="screenshots/Simulator Screenshot - iPhone 17 - 2025-09-13 at 11.18.42.png">

### Health Impact Analysis & Details
<img width="300" alt="Health Impact Calculations" src="screenshots/Simulator Screenshot - iPhone 17 - 2025-09-13 at 11.19.10.png">

*Privacy-first noise monitoring with scientific health impact calculations*

</div>

## 🌟 Features

### Real-Time Noise Monitoring
- **Continuous monitoring** of environmental noise levels
- **Stable dB readings** with advanced smoothing algorithms
- **Device-specific calibration** for accurate measurements
- **Visual stability indicators** for reliable readings

### Health Impact Analysis
- **Scientific calculations** based on WHO, NIOSH, and EEA research
- **Hearing damage risk** assessment with NIOSH formulas
- **Cardiovascular risk** calculations for different age groups
- **Life expectancy impact** based on chronic noise exposure
- **Cognitive impact** analysis for children
- **Detailed explanations** with tap-to-learn functionality

### Privacy-First Architecture
- **Zero audio storage** - only decibel levels are processed
- **Automatic file cleanup** - no audio files remain on device
- **Privacy verification** built into the app
- **Metadata-only sync** for community data collection

### Smart Features
- **Real-world comparisons** (library, traffic, concert levels)
- **Safe exposure time** calculations
- **Health recommendations** based on current risk levels
- **Report generation** for sharing noise data
- **Location-aware** data collection (anonymous)

## 📱 Requirements

- **iOS 15.0+**
- **iPhone** (microphone required)
- **Microphone permissions** for noise measurement
- **Location permissions** (optional, for community mapping)
- **Notification permissions** (optional, for danger alerts)

## 🚀 Getting Started

### Installation

1. Clone the repository:
   ```bash
   git clone git@github.com:yashrmaa/noisemeter.git
   cd noisemeter
   ```

2. Open in Xcode:
   ```bash
   open noisemeter.xcodeproj
   ```

3. **Follow the [Device Testing Guide](DEVICE_TESTING_GUIDE.md)** for detailed setup instructions

### Quick Setup

1. **Connect your iPhone** to your Mac
2. **Sign in to Xcode** with your Apple ID (Preferences → Accounts)
3. **Select your device** as the build target
4. **Press ⌘+R** to build and run
5. **Grant microphone permission** when prompted
6. **Start monitoring** - the app begins measuring immediately!

## 🔬 How It Works

### Scientific Accuracy
The app uses medically-validated formulas from leading health organizations:

- **NIOSH Hearing Formula**: `SafeTime = 8 hours × 2^((85dB - CurrentdB) / 3dB)`
- **WHO Cardiovascular Risk**: Progressive risk increases starting at 55dB
- **EEA Life Expectancy**: Epidemiological data on chronic noise exposure
- **Cognitive Impact**: Children's learning performance reduction rates

### Technical Architecture
- **AVAudioEngine** for real-time audio level monitoring
- **Core Data + CloudKit** for local storage and sync
- **SwiftUI** with advanced layout for all screen sizes  
- **Combine** for reactive programming patterns
- **Privacy-by-design** with automatic cleanup systems

## 📊 Health Impact Calculations

### Hearing Damage Risk
- Uses NIOSH occupational safety standards
- Accounts for age and existing conditions
- Progressive risk assessment with exposure time

### Cardiovascular Impact
- Based on WHO Environmental Noise Guidelines
- Age-adjusted risk multipliers
- Chronic stress response modeling

### Life Expectancy
- Epidemiological research from noise pollution studies
- Accounts for occupational vs. environmental exposure
- Cumulative health impact assessment

### Cognitive Effects (Children)
- Learning and attention impact calculations
- Speech development considerations
- Academic performance correlations

## 🌍 Community Impact

### Anonymous Data Collection
- **Differential privacy** for community noise mapping
- **No personal data** collection - only noise levels and approximate location
- **Contribute to India's first noise pollution map**
- **Help identify noise hotspots** in urban areas

### Future Vision
- **Google Maps for noise** - comprehensive noise pollution mapping
- **Policy advocacy** with data-driven insights
- **Public health research** contributions
- **Community awareness** campaigns

## 🔒 Privacy Guarantees

### What We DON'T Collect
- ❌ **Audio recordings** - never stored, even temporarily
- ❌ **Exact locations** - only approximate areas for mapping
- ❌ **Personal information** - completely anonymous
- ❌ **Usage patterns** - no behavioral tracking

### What We DO Collect (Anonymously)
- ✅ **Decibel levels** - for community noise mapping
- ✅ **Approximate location** - rounded to protect privacy
- ✅ **Time/date** - for temporal noise pattern analysis
- ✅ **Noise source type** - traffic, construction, etc.

### Built-in Privacy Tools
- **Privacy verification button** - check for any audio files
- **Automatic cleanup** - removes any temporary files
- **Open source** - audit the code yourself
- **Local processing** - health calculations done on-device

## 🛠️ Development

### Project Structure
```
noisemeter/
├── AudioEngine.swift          # Core audio processing
├── ContentView.swift          # Main UI
├── HealthCalculator.swift     # Medical calculations
├── HealthImpactView.swift     # Health impact display
├── HealthImpactDetailView.swift # Detailed explanations
├── MetadataSyncManager.swift  # Anonymous data sync
├── LocationManager.swift     # Privacy-safe location
├── NotificationManager.swift  # Danger alerts
└── SyncSettingsView.swift     # User preferences
```

### Key Classes
- **AudioEngine**: Privacy-first audio level monitoring
- **HealthCalculator**: WHO/NIOSH medical formulas
- **MetadataSyncManager**: Anonymous community data collection
- **HealthImpactDetailView**: Educational explanations

### Build Requirements
- Xcode 15.0+
- Swift 5.9+
- iOS Deployment Target: 15.0+

## 🧪 Testing

### Real-World Testing Scenarios
- **Quiet room**: 30-40dB (library, bedroom)
- **Normal conversation**: 50-60dB  
- **Busy street**: 70-80dB
- **Construction site**: 85-95dB
- **Concert/club**: 100-110dB

### Debugging Features
- Real-time audio power level logging
- Outlier detection and smoothing visualization
- Privacy verification tools
- Health calculation validation

## 📈 Roadmap

### Phase 1: Core App ✅
- [x] Real-time noise monitoring
- [x] Health impact calculations
- [x] Privacy-first architecture
- [x] Device testing ready

### Phase 2: Community Features
- [ ] Anonymous data sync implementation
- [ ] Community noise map visualization
- [ ] Trend analysis and reporting
- [ ] App Store submission

### Phase 3: Advanced Features  
- [ ] Apple Watch companion app
- [ ] Siri Shortcuts integration
- [ ] HealthKit integration
- [ ] Advanced noise source identification

### Phase 4: Social Impact
- [ ] Public API for researchers
- [ ] Government data sharing partnerships
- [ ] Educational institution collaborations
- [ ] Policy advocacy tools

## 🤝 Contributing

We welcome contributions! Please see our [Contributing Guidelines](CONTRIBUTING.md) for details.

### Areas where help is needed:
- **iOS development** - UI improvements, performance optimization
- **Health research** - validating medical calculations
- **Design** - app icon, screenshots, marketing materials  
- **Testing** - device compatibility, edge cases
- **Documentation** - user guides, API documentation

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

### Scientific Sources
- **World Health Organization** - Environmental Noise Guidelines
- **NIOSH** - Occupational Safety and Health Administration
- **European Environment Agency** - Noise Pollution Research
- **EPA** - Environmental Protection Agency Guidelines

### Inspiration
Built to address noise pollution's impact on **300+ million urban Indians** by making abstract decibel readings concrete and actionable.

---

**Made with ❤️ for healthier, quieter communities**

*Have questions? Found a bug? Want to contribute? [Open an issue](https://github.com/yashrmaa/noisemeter/issues)!*