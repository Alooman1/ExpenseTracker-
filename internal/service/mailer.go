package service

import (
	"fmt"
	"log"
	"net/smtp"
	"strings"
)

// Mailer sends transactional email over SMTP. When Host is empty it operates in
// a dev fallback mode that logs messages to stdout instead of sending them.
type Mailer struct {
	Host string
	Port string
	User string
	Pass string
	From string
}

func NewMailer(host, port, user, pass, from string) *Mailer {
	return &Mailer{Host: host, Port: port, User: user, Pass: pass, From: from}
}

func (m *Mailer) enabled() bool {
	return m.Host != "" && m.From != ""
}

// Send delivers a plain-text email. In dev fallback mode it logs the contents.
func (m *Mailer) Send(to, subject, body string) error {
	if !m.enabled() {
		log.Printf("[mailer:dev] would send to %s | %s\n%s", to, subject, body)
		return nil
	}

	msg := strings.Builder{}
	msg.WriteString(fmt.Sprintf("From: %s\r\n", m.From))
	msg.WriteString(fmt.Sprintf("To: %s\r\n", to))
	msg.WriteString(fmt.Sprintf("Subject: %s\r\n", subject))
	msg.WriteString("MIME-Version: 1.0\r\n")
	msg.WriteString("Content-Type: text/plain; charset=\"utf-8\"\r\n")
	msg.WriteString("\r\n")
	msg.WriteString(body)

	addr := m.Host + ":" + m.Port
	auth := smtp.PlainAuth("", m.User, m.Pass, m.Host)
	if err := smtp.SendMail(addr, auth, m.From, []string{to}, []byte(msg.String())); err != nil {
		return fmt.Errorf("send mail: %w", err)
	}
	return nil
}
