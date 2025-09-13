import SwiftUI
import UIKit
import PDFKit
import Foundation
import CoreData

class ReportGenerator: ObservableObject {
    
    func generateShareableImage(
        dbLevel: Float,
        healthImpact: HealthImpact,
        location: String?,
        duration: TimeInterval,
        timestamp: Date = Date()
    ) -> UIImage? {
        
        let size = CGSize(width: 600, height: 800)
        let renderer = UIGraphicsImageRenderer(size: size)
        
        return renderer.image { context in
            let cgContext = context.cgContext
            
            // Background
            UIColor.systemBackground.setFill()
            cgContext.fill(CGRect(origin: .zero, size: size))
            
            // Header
            drawHeader(in: cgContext, size: size, dbLevel: dbLevel, timestamp: timestamp)
            
            // Main dB Display
            drawMainDBDisplay(in: cgContext, size: size, dbLevel: dbLevel)
            
            // Health Impact Cards
            drawHealthImpactCards(in: cgContext, size: size, healthImpact: healthImpact)
            
            // Location and Duration
            drawLocationInfo(in: cgContext, size: size, location: location, duration: duration)
            
            // Warning Message
            drawWarningMessage(in: cgContext, size: size, dbLevel: dbLevel)
            
            // Footer
            drawFooter(in: cgContext, size: size)
        }
    }
    
    func generatePDFReport(
        records: [NoiseRecord],
        dateRange: DateInterval,
        dailyExposure: DailyExposure
    ) -> Data? {
        let pdfMetaData = [
            kCGPDFContextCreator: "NoiseMeter",
            kCGPDFContextTitle: "Noise Pollution Health Impact Report"
        ]
        
        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = pdfMetaData as [String: Any]
        
        let pageRect = CGRect(x: 0, y: 0, width: 612, height: 792) // 8.5 x 11 inch
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)
        
        return renderer.pdfData { context in
            context.beginPage()
            
            drawPDFHeader(in: context.cgContext, pageRect: pageRect, dateRange: dateRange)
            drawPDFSummary(in: context.cgContext, pageRect: pageRect, dailyExposure: dailyExposure)
            drawPDFHealthAnalysis(in: context.cgContext, pageRect: pageRect, records: records)
            drawPDFRecommendations(in: context.cgContext, pageRect: pageRect, dailyExposure: dailyExposure)
            drawPDFLegalDisclaimer(in: context.cgContext, pageRect: pageRect)
        }
    }
    
    // MARK: - Image Generation Helpers
    
    private func drawHeader(in context: CGContext, size: CGSize, dbLevel: Float, timestamp: Date) {
        context.saveGState()
        
        // App title
        let title = "🔊 NoiseMeter Health Report"
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 24),
            .foregroundColor: UIColor.label
        ]
        let titleString = NSAttributedString(string: title, attributes: titleAttributes)
        let titleRect = CGRect(x: 20, y: 30, width: size.width - 40, height: 40)
        titleString.draw(in: titleRect)
        
        // Timestamp
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        let timeString = formatter.string(from: timestamp)
        
        let timeAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 16),
            .foregroundColor: UIColor.secondaryLabel
        ]
        let timeNSString = NSAttributedString(string: timeString, attributes: timeAttributes)
        let timeRect = CGRect(x: 20, y: 70, width: size.width - 40, height: 25)
        timeNSString.draw(in: timeRect)
        
        context.restoreGState()
    }
    
    private func drawMainDBDisplay(in context: CGContext, size: CGSize, dbLevel: Float) {
        context.saveGState()
        
        let centerX = size.width / 2
        let centerY: CGFloat = 180
        
        // Background circle
        let circleRect = CGRect(x: centerX - 80, y: centerY - 80, width: 160, height: 160)
        let backgroundColor = getDecibelUIColor(dbLevel).cgColor
        context.setFillColor(backgroundColor)
        context.fillEllipse(in: circleRect)
        
        // dB Value
        let dbText = "\(Int(dbLevel))"
        let dbAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 48),
            .foregroundColor: UIColor.white
        ]
        let dbString = NSAttributedString(string: dbText, attributes: dbAttributes)
        let dbSize = dbString.size()
        let dbRect = CGRect(
            x: centerX - dbSize.width / 2,
            y: centerY - dbSize.height / 2 - 10,
            width: dbSize.width,
            height: dbSize.height
        )
        dbString.draw(in: dbRect)
        
        // "dB" label
        let unitAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 20),
            .foregroundColor: UIColor.white
        ]
        let unitString = NSAttributedString(string: "dB", attributes: unitAttributes)
        let unitSize = unitString.size()
        let unitRect = CGRect(
            x: centerX - unitSize.width / 2,
            y: centerY + 15,
            width: unitSize.width,
            height: unitSize.height
        )
        unitString.draw(in: unitRect)
        
        // Status text
        let status = getNoiseStatus(dbLevel)
        let statusAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 18),
            .foregroundColor: getDecibelUIColor(dbLevel)
        ]
        let statusString = NSAttributedString(string: status.uppercased(), attributes: statusAttributes)
        let statusSize = statusString.size()
        let statusRect = CGRect(
            x: centerX - statusSize.width / 2,
            y: centerY + 100,
            width: statusSize.width,
            height: statusSize.height
        )
        statusString.draw(in: statusRect)
        
        context.restoreGState()
    }
    
    private func drawHealthImpactCards(in context: CGContext, size: CGSize, healthImpact: HealthImpact) {
        context.saveGState()
        
        let cardWidth: CGFloat = (size.width - 60) / 2
        let cardHeight: CGFloat = 80
        let startY: CGFloat = 350
        
        // Hearing Loss Card
        drawHealthCard(
            in: context,
            rect: CGRect(x: 20, y: startY, width: cardWidth, height: cardHeight),
            title: "Hearing Damage",
            value: String(format: "%.1f%%", healthImpact.hearingLossPercent),
            icon: "👂",
            color: getHearingUIColor(healthImpact.hearingLossPercent)
        )
        
        // Cardiovascular Risk Card
        drawHealthCard(
            in: context,
            rect: CGRect(x: 40 + cardWidth, y: startY, width: cardWidth, height: cardHeight),
            title: "Heart Risk",
            value: String(format: "+%.0f%%", healthImpact.cardiovascularRiskIncrease),
            icon: "❤️",
            color: getCardiovascularUIColor(healthImpact.cardiovascularRiskIncrease)
        )
        
        // Life Years Lost Card
        drawHealthCard(
            in: context,
            rect: CGRect(x: 20, y: startY + 100, width: cardWidth, height: cardHeight),
            title: "Life Impact",
            value: String(format: "%.1f years", healthImpact.lifeYearsLost),
            icon: "⏰",
            color: getLifeImpactUIColor(healthImpact.lifeYearsLost)
        )
        
        // Stress Level Card
        drawHealthCard(
            in: context,
            rect: CGRect(x: 40 + cardWidth, y: startY + 100, width: cardWidth, height: cardHeight),
            title: "Stress Level",
            value: healthImpact.stressLevel.rawValue,
            icon: "🧠",
            color: getStressUIColor(healthImpact.stressLevel)
        )
        
        context.restoreGState()
    }
    
    private func drawHealthCard(in context: CGContext, rect: CGRect, title: String, value: String, icon: String, color: UIColor) {
        context.saveGState()
        
        // Card background
        context.setFillColor(color.withAlphaComponent(0.1).cgColor)
        context.fill(rect)
        
        // Card border
        context.setStrokeColor(color.cgColor)
        context.setLineWidth(2)
        context.stroke(rect)
        
        // Icon
        let iconAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 24),
        ]
        let iconString = NSAttributedString(string: icon, attributes: iconAttributes)
        let iconRect = CGRect(x: rect.minX + 10, y: rect.minY + 10, width: 30, height: 30)
        iconString.draw(in: iconRect)
        
        // Value
        let valueAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 16),
            .foregroundColor: color
        ]
        let valueString = NSAttributedString(string: value, attributes: valueAttributes)
        let valueRect = CGRect(x: rect.minX + 50, y: rect.minY + 10, width: rect.width - 60, height: 25)
        valueString.draw(in: valueRect)
        
        // Title
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: UIColor.secondaryLabel
        ]
        let titleString = NSAttributedString(string: title, attributes: titleAttributes)
        let titleRect = CGRect(x: rect.minX + 50, y: rect.minY + 40, width: rect.width - 60, height: 20)
        titleString.draw(in: titleRect)
        
        context.restoreGState()
    }
    
    private func drawLocationInfo(in context: CGContext, size: CGSize, location: String?, duration: TimeInterval) {
        context.saveGState()
        
        let y: CGFloat = 580
        
        // Location
        if let location = location {
            let locationText = "📍 \(location)"
            let locationAttributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14),
                .foregroundColor: UIColor.label
            ]
            let locationString = NSAttributedString(string: locationText, attributes: locationAttributes)
            let locationRect = CGRect(x: 20, y: y, width: size.width - 40, height: 20)
            locationString.draw(in: locationRect)
        }
        
        // Duration
        let durationText = "⏱ Duration: \(formatDuration(duration))"
        let durationAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14),
            .foregroundColor: UIColor.label
        ]
        let durationString = NSAttributedString(string: durationText, attributes: durationAttributes)
        let durationRect = CGRect(x: 20, y: y + 25, width: size.width - 40, height: 20)
        durationString.draw(in: durationRect)
        
        context.restoreGState()
    }
    
    private func drawWarningMessage(in context: CGContext, size: CGSize, dbLevel: Float) {
        context.saveGState()
        
        let warningMessage = getWarningMessage(dbLevel: dbLevel)
        let warningAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14),
            .foregroundColor: UIColor.systemRed
        ]
        let warningString = NSAttributedString(string: warningMessage, attributes: warningAttributes)
        let warningRect = CGRect(x: 20, y: 650, width: size.width - 40, height: 60)
        warningString.draw(in: warningRect)
        
        context.restoreGState()
    }
    
    private func drawFooter(in context: CGContext, size: CGSize) {
        context.saveGState()
        
        let footerText = "Generated by NoiseMeter • Making noise pollution health impacts visible\nShare this report to raise awareness about noise pollution"
        let footerAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 12),
            .foregroundColor: UIColor.tertiaryLabel
        ]
        let footerString = NSAttributedString(string: footerText, attributes: footerAttributes)
        let footerRect = CGRect(x: 20, y: size.height - 60, width: size.width - 40, height: 50)
        footerString.draw(in: footerRect)
        
        context.restoreGState()
    }
    
    // MARK: - PDF Generation Helpers
    
    private func drawPDFHeader(in context: CGContext, pageRect: CGRect, dateRange: DateInterval) {
        // Implementation for PDF header
        let title = "NoiseMeter Health Impact Report"
        let titleAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 20),
            .foregroundColor: UIColor.black
        ]
        let titleString = NSAttributedString(string: title, attributes: titleAttributes)
        titleString.draw(at: CGPoint(x: 50, y: 50))
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        let dateText = "Period: \(formatter.string(from: dateRange.start)) - \(formatter.string(from: dateRange.end))"
        let dateAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 14),
            .foregroundColor: UIColor.darkGray
        ]
        let dateString = NSAttributedString(string: dateText, attributes: dateAttributes)
        dateString.draw(at: CGPoint(x: 50, y: 80))
    }
    
    private func drawPDFSummary(in context: CGContext, pageRect: CGRect, dailyExposure: DailyExposure) {
        // Implementation for PDF summary section
    }
    
    private func drawPDFHealthAnalysis(in context: CGContext, pageRect: CGRect, records: [NoiseRecord]) {
        // Implementation for PDF health analysis
    }
    
    private func drawPDFRecommendations(in context: CGContext, pageRect: CGRect, dailyExposure: DailyExposure) {
        // Implementation for PDF recommendations
    }
    
    private func drawPDFLegalDisclaimer(in context: CGContext, pageRect: CGRect) {
        // Implementation for PDF legal disclaimer
    }
    
    // MARK: - Utility Functions
    
    private func getDecibelUIColor(_ db: Float) -> UIColor {
        switch db {
        case 0..<70: return .systemGreen
        case 70..<85: return .systemYellow
        case 85..<100: return .systemRed
        default: return .systemRed
        }
    }
    
    private func getHearingUIColor(_ percent: Float) -> UIColor {
        switch percent {
        case 0..<1: return .systemGreen
        case 1..<5: return .systemYellow
        case 5..<15: return .systemOrange
        default: return .systemRed
        }
    }
    
    private func getCardiovascularUIColor(_ percent: Float) -> UIColor {
        switch percent {
        case 0..<10: return .systemGreen
        case 10..<25: return .systemYellow
        case 25..<50: return .systemOrange
        default: return .systemRed
        }
    }
    
    private func getLifeImpactUIColor(_ years: Float) -> UIColor {
        switch years {
        case 0..<0.5: return .systemGreen
        case 0.5..<1.5: return .systemYellow
        case 1.5..<3: return .systemOrange
        default: return .systemRed
        }
    }
    
    private func getStressUIColor(_ level: HealthImpact.StressLevel) -> UIColor {
        switch level {
        case .minimal: return .systemGreen
        case .moderate: return .systemYellow
        case .high: return .systemOrange
        case .severe, .critical: return .systemRed
        }
    }
    
    private func getNoiseStatus(_ db: Float) -> String {
        switch db {
        case 0..<70: return "Safe"
        case 70..<85: return "Caution"
        case 85..<100: return "Dangerous"
        default: return "Extreme Danger"
        }
    }
    
    private func getWarningMessage(dbLevel: Float) -> String {
        switch dbLevel {
        case 85...:
            return "⚠️ DANGER: Immediate hearing damage risk. Prolonged exposure can cause permanent hearing loss, increased heart disease risk, and reduced life expectancy."
        case 70..<85:
            return "⚠️ CAUTION: Prolonged exposure may cause health issues including hearing damage and cardiovascular problems."
        default:
            return "✅ Current levels are within safe ranges for extended exposure."
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}