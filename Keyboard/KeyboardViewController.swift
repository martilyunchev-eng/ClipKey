import UIKit

final class KeyboardViewController: UIInputViewController, UITableViewDataSource, UITableViewDelegate {

    // MARK: - Storage
    private let store = UserDefaults.standard
    private let historyKey = "clip_history"
    private let maxItems = 30
    private var history: [String] = []
    private var lastChangeCount = -1
    private var timer: Timer?

    // MARK: - UI
    private let pasteButton = UIButton(type: .system)
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let infoLabel = UILabel()
    private let globeButton = UIButton(type: .system)
    private var heightConstraint: NSLayoutConstraint?

    override func viewDidLoad() {
        super.viewDidLoad()
        history = store.stringArray(forKey: historyKey) ?? []
        buildUI()
        updateUI()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        checkClipboard()
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkClipboard()
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        timer?.invalidate()
        timer = nil
    }

    override func viewWillLayoutSubviews() {
        super.viewWillLayoutSubviews()
        globeButton.isHidden = !needsInputModeSwitchKey
    }

    // MARK: - Clipboard
    private func checkClipboard() {
        guard hasFullAccess else {
            updateUI()
            return
        }
        let pasteboard = UIPasteboard.general
        // changeCount does not read contents, so it is cheap and silent.
        guard pasteboard.changeCount != lastChangeCount else { return }
        lastChangeCount = pasteboard.changeCount

        if pasteboard.hasStrings,
           let text = pasteboard.string,
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            history.removeAll { $0 == text }
            history.insert(text, at: 0)
            if history.count > maxItems {
                history = Array(history.prefix(maxItems))
            }
            save()
        }
        updateUI()
    }

    private func save() {
        store.set(history, forKey: historyKey)
    }

    // MARK: - Actions
    @objc private func pasteLatest() {
        guard let first = history.first else { return }
        textDocumentProxy.insertText(first)
    }

    @objc private func insertSpace() { textDocumentProxy.insertText(" ") }
    @objc private func insertReturn() { textDocumentProxy.insertText("\n") }
    @objc private func deleteBackward() { textDocumentProxy.deleteBackward() }

    // MARK: - UI building
    private func buildUI() {
        view.backgroundColor = .clear

        let h = view.heightAnchor.constraint(equalToConstant: 290)
        h.priority = .defaultHigh
        h.isActive = true
        heightConstraint = h

        // Big paste button
        pasteButton.titleLabel?.font = .systemFont(ofSize: 17, weight: .semibold)
        pasteButton.titleLabel?.lineBreakMode = .byTruncatingTail
        pasteButton.contentHorizontalAlignment = .leading
        pasteButton.backgroundColor = .systemBlue
        pasteButton.setTitleColor(.white, for: .normal)
        pasteButton.setTitleColor(UIColor.white.withAlphaComponent(0.5), for: .disabled)
        pasteButton.layer.cornerRadius = 10
        pasteButton.contentEdgeInsets = UIEdgeInsets(top: 0, left: 14, bottom: 0, right: 14)
        pasteButton.addTarget(self, action: #selector(pasteLatest), for: .touchUpInside)

        // Info label (shown when full access is off or history is empty)
        infoLabel.font = .systemFont(ofSize: 14)
        infoLabel.textColor = .secondaryLabel
        infoLabel.numberOfLines = 0
        infoLabel.textAlignment = .center

        // History list
        tableView.dataSource = self
        tableView.delegate = self
        tableView.backgroundColor = .clear
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 44
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.backgroundView = infoLabel

        // Bottom row
        globeButton.setImage(UIImage(systemName: "globe"), for: .normal)
        globeButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)

        let spaceButton = makeKey(title: "интервал", action: #selector(insertSpace))
        let deleteButton = makeKey(symbol: "delete.left", action: #selector(deleteBackward))
        let returnButton = makeKey(symbol: "return", action: #selector(insertReturn))
        styleKey(globeButton)

        let bottomRow = UIStackView(arrangedSubviews: [globeButton, spaceButton, deleteButton, returnButton])
        bottomRow.axis = .horizontal
        bottomRow.spacing = 6
        bottomRow.distribution = .fill
        globeButton.widthAnchor.constraint(equalToConstant: 48).isActive = true
        deleteButton.widthAnchor.constraint(equalToConstant: 56).isActive = true
        returnButton.widthAnchor.constraint(equalToConstant: 56).isActive = true

        let stack = UIStackView(arrangedSubviews: [pasteButton, tableView, bottomRow])
        stack.axis = .vertical
        stack.spacing = 6
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -6),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 6),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4),
            pasteButton.heightAnchor.constraint(equalToConstant: 48),
            bottomRow.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    private func makeKey(title: String? = nil, symbol: String? = nil, action: Selector) -> UIButton {
        let b = UIButton(type: .system)
        if let title = title { b.setTitle(title, for: .normal) }
        if let symbol = symbol { b.setImage(UIImage(systemName: symbol), for: .normal) }
        b.addTarget(self, action: action, for: .touchUpInside)
        styleKey(b)
        return b
    }

    private func styleKey(_ b: UIButton) {
        b.backgroundColor = .secondarySystemBackground
        b.tintColor = .label
        b.setTitleColor(.label, for: .normal)
        b.layer.cornerRadius = 8
        b.titleLabel?.font = .systemFont(ofSize: 16)
    }

    private func updateUI() {
        if !hasFullAccess {
            pasteButton.setTitle("Нужен е „Пълен достъп“", for: .normal)
            pasteButton.isEnabled = false
            infoLabel.text = "Включи го тук:\nНастройки → Общи → Клавиатура → Клавиатури → ClipKey → Разрешаване на пълен достъп"
        } else if let first = history.first {
            let preview = first.replacingOccurrences(of: "\n", with: " ")
            pasteButton.setTitle("Постави: \(preview)", for: .normal)
            pasteButton.isEnabled = true
            infoLabel.text = nil
        } else {
            pasteButton.setTitle("Още няма копирано", for: .normal)
            pasteButton.isEnabled = false
            infoLabel.text = "Копирай текст отнякъде и той ще се появи тук."
        }
        tableView.reloadData()
    }

    // MARK: - Table
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        hasFullAccess ? history.count : 0
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.backgroundColor = .clear
        cell.textLabel?.text = history[indexPath.row]
        cell.textLabel?.numberOfLines = 2
        cell.textLabel?.font = .systemFont(ofSize: 15)
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        textDocumentProxy.insertText(history[indexPath.row])
    }

    func tableView(_ tableView: UITableView,
                   trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let delete = UIContextualAction(style: .destructive, title: "Изтрий") { [weak self] _, _, done in
            guard let self = self else { return done(false) }
            self.history.remove(at: indexPath.row)
            self.save()
            self.updateUI()
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [delete])
    }
}
