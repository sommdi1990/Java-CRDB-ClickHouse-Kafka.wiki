# Git Workflow

## هدف

Git workflow برای collaboration.

## Branch Strategy

### Main Branches

- **main**: Production code
- **develop**: Development branch

### Feature Branches

- **feature/**: برای features جدید
- **bugfix/**: برای bug fixes
- **hotfix/**: برای urgent fixes

## Workflow

### Feature Development

```bash
git checkout develop
git pull
git checkout -b feature/new-feature
# Develop feature
git commit -m "Add new feature"
git push origin feature/new-feature
# Create Pull Request
```

### Code Review

- Pull Request creation
- Code review
- Approval
- Merge

## Commit Messages

### Format

```
type(scope): subject

body

footer
```

### Types

- **feat**: New feature
- **fix**: Bug fix
- **docs**: Documentation
- **refactor**: Code refactoring

## Best Practices

1. **Small Commits**: commits کوچک
2. **Clear Messages**: پیام‌های واضح
3. **Regular Pulls**: pull منظم
4. **Code Reviews**: بررسی کد

