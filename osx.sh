#!/usr/bin/env bash

echo -e "\\n\\nSetting OS X settings"
echo "=============================="

echo "Finder: show all filename extensions"
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

echo "Finder: show hidden files"
defaults write com.apple.finder AppleShowAllFiles -bool true

echo "Finder: use current directory as default search scope"
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"

echo "Finder: show path bar"
defaults write com.apple.finder ShowPathbar -bool true

echo "Finder: show status bar"
defaults write com.apple.finder ShowStatusBar -bool true

echo "Dock: automatically hide and show"
defaults write com.apple.dock autohide -bool true

# Recommended by AeroSpace; also fine without it
echo "Mission Control: group windows by application"
defaults write com.apple.dock expose-group-apps -bool true

echo "Mission Control: don't rearrange Spaces by most recent use"
defaults write com.apple.dock mru-spaces -bool false

echo "Restarting Finder and Dock to apply changes"
killall Finder Dock
