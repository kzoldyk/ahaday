import React, { useState } from 'react';
import {
  View,
  Text,
  StyleSheet,
  TouchableOpacity,
  TextInput,
  KeyboardAvoidingView,
  Platform,
  ScrollView,
} from 'react-native';
import { router } from 'expo-router';
import { SafeAreaView } from 'react-native-safe-area-context';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { Colors } from '@/constants/Colors';
import { Typography } from '@/constants/Typography';
import { Spacing } from '@/constants/Spacing';
import { FocusArea, LessonTime, OnboardingData } from '@/types';

export const ONBOARDING_STORAGE_KEY = '@ahaday_onboarding_data';
export const ONBOARDING_COMPLETED_KEY = '@ahaday_onboarding_completed';

export default function OnboardingScreen() {
  const [step, setStep] = useState<1 | 2 | 3>(1);
  const [focusArea, setFocusArea] = useState<FocusArea>('both');
  const [lessonTime, setLessonTime] = useState<LessonTime>('morning');
  const [name, setName] = useState<string>('');

  const finishOnboarding = async () => {
    const data: OnboardingData = {
      focusArea,
      lessonTime,
      name: name.trim() || undefined,
    };

    try {
      await AsyncStorage.setItem(ONBOARDING_STORAGE_KEY, JSON.stringify(data));
      await AsyncStorage.setItem(ONBOARDING_COMPLETED_KEY, 'true');
    } catch {
      // Ignore storage errors and proceed gracefully
    }

    router.replace('/(tabs)');
  };

  return (
    <SafeAreaView style={styles.container}>
      {/* Progress Header */}
      <View style={styles.header}>
        {step > 1 ? (
          <TouchableOpacity
            style={styles.headerButton}
            onPress={() => setStep((s) => (s - 1) as 1 | 2 | 3)}
          >
            <Text style={styles.headerButtonText}>← Back</Text>
          </TouchableOpacity>
        ) : (
          <View style={styles.headerSpacer} />
        )}

        <View style={styles.indicatorContainer}>
          {[1, 2, 3].map((s) => (
            <View
              key={s}
              style={[
                styles.indicatorDot,
                step === s && styles.indicatorDotActive,
                step > s && styles.indicatorDotCompleted,
              ]}
            />
          ))}
        </View>

        {step === 3 ? (
          <TouchableOpacity style={styles.headerButton} onPress={finishOnboarding}>
            <Text style={styles.headerButtonText}>Skip</Text>
          </TouchableOpacity>
        ) : (
          <View style={styles.headerSpacer} />
        )}
      </View>

      <KeyboardAvoidingView
        behavior={Platform.OS === 'ios' ? 'padding' : undefined}
        style={{ flex: 1 }}
      >
        <ScrollView
          contentContainerStyle={styles.scrollContent}
          keyboardShouldPersistTaps="handled"
        >
          {step === 1 && (
            <View style={styles.stepContainer}>
              <Text style={styles.badge}>STEP 1 OF 3</Text>
              <Text style={styles.title}>What do you want to learn first?</Text>
              <Text style={styles.subtitle}>
                One actionable 2-minute insight every single day.
              </Text>

              <View style={styles.optionsList}>
                <TouchableOpacity
                  style={[
                    styles.optionCard,
                    focusArea === 'health' && styles.optionCardSelected,
                  ]}
                  activeOpacity={0.8}
                  onPress={() => setFocusArea('health')}
                >
                  <Text style={styles.optionEmoji}>❤️</Text>
                  <View style={styles.optionTextCol}>
                    <Text style={styles.optionTitle}>Health & Body Basics</Text>
                    <Text style={styles.optionDesc}>
                      Energy, sleep, minerals, and signals your body sends.
                    </Text>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity
                  style={[
                    styles.optionCard,
                    focusArea === 'communication' && styles.optionCardSelected,
                  ]}
                  activeOpacity={0.8}
                  onPress={() => setFocusArea('communication')}
                >
                  <Text style={styles.optionEmoji}>💬</Text>
                  <View style={styles.optionTextCol}>
                    <Text style={styles.optionTitle}>Communication & Confidence</Text>
                    <Text style={styles.optionDesc}>
                      Pausing before speaking, freeze response, and saying no.
                    </Text>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity
                  style={[
                    styles.optionCard,
                    focusArea === 'both' && styles.optionCardSelected,
                  ]}
                  activeOpacity={0.8}
                  onPress={() => setFocusArea('both')}
                >
                  <Text style={styles.optionEmoji}>🌱</Text>
                  <View style={styles.optionTextCol}>
                    <Text style={styles.optionTitle}>A bit of both</Text>
                    <Text style={styles.optionDesc}>
                      Rotate daily between body awareness and human skills.
                    </Text>
                  </View>
                </TouchableOpacity>
              </View>

              <TouchableOpacity
                style={styles.primaryButton}
                activeOpacity={0.85}
                onPress={() => setStep(2)}
              >
                <Text style={styles.primaryButtonText}>Continue →</Text>
              </TouchableOpacity>
            </View>
          )}

          {step === 2 && (
            <View style={styles.stepContainer}>
              <Text style={styles.badge}>STEP 2 OF 3</Text>
              <Text style={styles.title}>When fits your routine best?</Text>
              <Text style={styles.subtitle}>
                Consistency beats intensity. 2 quiet minutes for yourself.
              </Text>

              <View style={styles.optionsList}>
                <TouchableOpacity
                  style={[
                    styles.optionCard,
                    lessonTime === 'morning' && styles.optionCardSelected,
                  ]}
                  activeOpacity={0.8}
                  onPress={() => setLessonTime('morning')}
                >
                  <Text style={styles.optionEmoji}>☀️</Text>
                  <View style={styles.optionTextCol}>
                    <Text style={styles.optionTitle}>Morning (with coffee/chai)</Text>
                    <Text style={styles.optionDesc}>
                      Kick off your day with an aha moment.
                    </Text>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity
                  style={[
                    styles.optionCard,
                    lessonTime === 'evening' && styles.optionCardSelected,
                  ]}
                  activeOpacity={0.8}
                  onPress={() => setLessonTime('evening')}
                >
                  <Text style={styles.optionEmoji}>🌙</Text>
                  <View style={styles.optionTextCol}>
                    <Text style={styles.optionTitle}>Evening (winding down)</Text>
                    <Text style={styles.optionDesc}>
                      Reflect and close out your day with intention.
                    </Text>
                  </View>
                </TouchableOpacity>

                <TouchableOpacity
                  style={[
                    styles.optionCard,
                    lessonTime === 'surprise' && styles.optionCardSelected,
                  ]}
                  activeOpacity={0.8}
                  onPress={() => setLessonTime('surprise')}
                >
                  <Text style={styles.optionEmoji}>✨</Text>
                  <View style={styles.optionTextCol}>
                    <Text style={styles.optionTitle}>Surprise me</Text>
                    <Text style={styles.optionDesc}>
                      Whenever you open the app, your daily lesson is ready.
                    </Text>
                  </View>
                </TouchableOpacity>
              </View>

              <TouchableOpacity
                style={styles.primaryButton}
                activeOpacity={0.85}
                onPress={() => setStep(3)}
              >
                <Text style={styles.primaryButtonText}>Continue →</Text>
              </TouchableOpacity>
            </View>
          )}

          {step === 3 && (
            <View style={styles.stepContainer}>
              <Text style={styles.badge}>FINAL STEP</Text>
              <Text style={styles.title}>What should we call you?</Text>
              <Text style={styles.subtitle}>
                No password. No email. No credit card. Just a name for your greeting.
              </Text>

              <View style={styles.inputWrapper}>
                <TextInput
                  style={styles.textInput}
                  placeholder="Your first name (optional)"
                  placeholderTextColor={Colors.textTertiary}
                  value={name}
                  onChangeText={setName}
                  autoFocus
                  maxLength={30}
                  returnKeyType="done"
                  onSubmitEditing={finishOnboarding}
                />
              </View>

              <View style={styles.privacyNote}>
                <Text style={styles.privacyIcon}>🔒</Text>
                <Text style={styles.privacyText}>
                  Your data stays strictly local on your device.
                </Text>
              </View>

              <TouchableOpacity
                style={styles.primaryButton}
                activeOpacity={0.85}
                onPress={finishOnboarding}
              >
                <Text style={styles.primaryButtonText}>Start Today's Lesson →</Text>
              </TouchableOpacity>
            </View>
          )}
        </ScrollView>
      </KeyboardAvoidingView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: Colors.background,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: Spacing.screenPadding,
    paddingVertical: Spacing.sm,
  },
  headerButton: {
    paddingVertical: Spacing.xs,
    paddingHorizontal: Spacing.xs,
    minWidth: 50,
  },
  headerSpacer: {
    minWidth: 50,
  },
  headerButtonText: {
    fontSize: Typography.size.sm,
    color: Colors.textSecondary,
    fontWeight: Typography.weight.medium,
  },
  indicatorContainer: {
    flexDirection: 'row',
    gap: 6,
  },
  indicatorDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    backgroundColor: Colors.border,
  },
  indicatorDotActive: {
    width: 24,
    backgroundColor: Colors.primary,
  },
  indicatorDotCompleted: {
    backgroundColor: Colors.primaryLight,
  },
  scrollContent: {
    flexGrow: 1,
    paddingHorizontal: Spacing.screenPadding,
    paddingTop: Spacing.lg,
    paddingBottom: Spacing.xxl,
  },
  stepContainer: {
    flex: 1,
  },
  badge: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.bold,
    color: Colors.primary,
    letterSpacing: 1.2,
    marginBottom: Spacing.xs,
  },
  title: {
    fontSize: Typography.size.xxl,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
    lineHeight: Typography.size.xxl * Typography.lineHeight.tight,
    marginBottom: Spacing.xs,
  },
  subtitle: {
    fontSize: Typography.size.base,
    color: Colors.textSecondary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
    marginBottom: Spacing.xl,
  },
  optionsList: {
    gap: Spacing.md,
    marginBottom: Spacing.xxl,
  },
  optionCard: {
    flexDirection: 'row',
    alignItems: 'center',
    padding: Spacing.md,
    borderRadius: 14,
    backgroundColor: Colors.surface,
    borderWidth: 1.5,
    borderColor: Colors.border,
    gap: Spacing.md,
  },
  optionCardSelected: {
    borderColor: Colors.primary,
    backgroundColor: Colors.primaryPale,
  },
  optionEmoji: {
    fontSize: 28,
  },
  optionTextCol: {
    flex: 1,
  },
  optionTitle: {
    fontSize: Typography.size.base,
    fontWeight: Typography.weight.semibold,
    color: Colors.textPrimary,
    marginBottom: 2,
  },
  optionDesc: {
    fontSize: Typography.size.xs,
    color: Colors.textSecondary,
    lineHeight: Typography.size.xs * Typography.lineHeight.normal,
  },
  inputWrapper: {
    marginBottom: Spacing.lg,
  },
  textInput: {
    backgroundColor: Colors.surface,
    borderWidth: 1.5,
    borderColor: Colors.border,
    borderRadius: 14,
    paddingHorizontal: Spacing.md,
    paddingVertical: Spacing.md,
    fontSize: Typography.size.md,
    color: Colors.textPrimary,
  },
  privacyNote: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: Spacing.xs,
    marginBottom: Spacing.xxl,
    paddingHorizontal: Spacing.xs,
  },
  privacyIcon: {
    fontSize: 14,
  },
  privacyText: {
    fontSize: Typography.size.xs,
    color: Colors.textTertiary,
  },
  primaryButton: {
    backgroundColor: Colors.primary,
    borderRadius: 14,
    paddingVertical: Spacing.md,
    alignItems: 'center',
    marginTop: 'auto',
  },
  primaryButtonText: {
    fontSize: Typography.size.md,
    fontWeight: Typography.weight.bold,
    color: '#FFFFFF',
  },
});
