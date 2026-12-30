using System;
using System.Linq;
using System.Windows.Forms;

namespace API_Example
{
    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();
            txtAPISecret.UseSystemPasswordChar = true;
        }

        private void BtnConnect_Click(object sender, EventArgs e)
        {
            var data = _4jawaly.GetSenders4jawaly(txtAPIkey.Text, txtAPISecret.Text);

            if (data != null && data.items != null && data.items.data != null)
            {
                var activeSender = data.items.data.Where(s => s.status == 1).ToList();
                cmbSenderNames.DataSource = activeSender;
                cmbSenderNames2.DataSource = activeSender;
                MessageBox.Show("تم الاتصال بنجاح | Connected");
            }
            else
            {
                MessageBox.Show("تعذر الاتصال | Connection failed");
            }
        }

        private void BtnSend_Click(object sender, EventArgs e)
        {
            var result = _4jawaly.Send4jawaly(txtAPIkey.Text, txtAPISecret.Text, cmbSenderNames2.Text, txtMobiles.Text, txtMessage.Text);

            MessageBox.Show(result);

        }

        private void button1_Click(object sender, EventArgs e)
        {
            var result = _4jawaly.GetBalance(txtAPIkey.Text, txtAPISecret.Text);

            MessageBox.Show(result);
        }
    }
}
