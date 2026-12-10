using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Drawing;
using System.Data;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace IPIS
{
    partial class ucTVDBoardSetting
    {
        private System.ComponentModel.IContainer components = null;

        protected override void Dispose(bool disposing)
        {
            if (disposing && (components != null))
            {
                components.Dispose();
            }
            base.Dispose(disposing);
        }

        #region Component Designer generated code

        private void InitializeComponent()
        {
            this.tableLayoutPanel1 = new System.Windows.Forms.TableLayoutPanel();
            this.tableLayoutPanel6 = new System.Windows.Forms.TableLayoutPanel();
            this.btndelete = new System.Windows.Forms.Button();
            this.btnSave = new System.Windows.Forms.Button();
            this.btn_close = new System.Windows.Forms.Button();
            this.lblboardHeader = new System.Windows.Forms.Label();
            this.groupBox1 = new System.Windows.Forms.GroupBox();
            this.tableLayoutPanel4 = new System.Windows.Forms.TableLayoutPanel();

            this.cmbDelayTime = new System.Windows.Forms.ComboBox();
            this.label15 = new System.Windows.Forms.Label();
            //this.lblSoftReset = new System.Windows.Forms.Label();
            //this.checkBoxSoftReset = new System.Windows.Forms.CheckBox();

            // NEW – Show Manual Messages (Display Property)
            this.lblShowManualMessages = new System.Windows.Forms.Label();
            this.chkShowManualMessages = new System.Windows.Forms.CheckBox();

            this.tableLayoutPanel2 = new System.Windows.Forms.TableLayoutPanel();
            this.groupBox2 = new System.Windows.Forms.GroupBox();
            this.tableLayoutPanel3 = new System.Windows.Forms.TableLayoutPanel();
            this.txtLocation = new System.Windows.Forms.TextBox();
            this.txtIpConfig = new System.Windows.Forms.TextBox();
            this.label10 = new System.Windows.Forms.Label();
            this.label6 = new System.Windows.Forms.Label();
            this.chkIsActive = new System.Windows.Forms.CheckBox();

            // No. of Lines (4..8)
            this.lblNoOfLine = new System.Windows.Forms.Label();
            this.cmbNoOfLine = new System.Windows.Forms.ComboBox();

            // Show Coaches
            this.lblShowCoaches = new System.Windows.Forms.Label();
            this.chkShowCoaches = new System.Windows.Forms.CheckBox();

            this.groupBox3 = new System.Windows.Forms.GroupBox();
            this.flow_layout_language = new System.Windows.Forms.FlowLayoutPanel();

            this.tableLayoutPanel1.SuspendLayout();
            this.tableLayoutPanel6.SuspendLayout();
            this.groupBox1.SuspendLayout();
            this.tableLayoutPanel4.SuspendLayout();
            this.tableLayoutPanel2.SuspendLayout();
            this.groupBox2.SuspendLayout();
            this.tableLayoutPanel3.SuspendLayout();
            this.groupBox3.SuspendLayout();
            this.SuspendLayout();

            // 
            // tableLayoutPanel1
            // 
            this.tableLayoutPanel1.BackColor = System.Drawing.Color.Beige;
            this.tableLayoutPanel1.ColumnCount = 2;
            this.tableLayoutPanel1.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 50F));
            this.tableLayoutPanel1.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 50F));
            this.tableLayoutPanel1.Controls.Add(this.tableLayoutPanel6, 0, 2);
            this.tableLayoutPanel1.Controls.Add(this.lblboardHeader, 0, 0);
            this.tableLayoutPanel1.Controls.Add(this.groupBox1, 1, 1);
            this.tableLayoutPanel1.Controls.Add(this.tableLayoutPanel2, 0, 1);
            this.tableLayoutPanel1.Dock = System.Windows.Forms.DockStyle.Fill;
            this.tableLayoutPanel1.Font = new System.Drawing.Font("Segoe UI", 10.2F, System.Drawing.FontStyle.Bold, System.Drawing.GraphicsUnit.Point, ((byte)(0)));
            this.tableLayoutPanel1.ForeColor = System.Drawing.SystemColors.ControlText;
            this.tableLayoutPanel1.Location = new System.Drawing.Point(0, 0);
            this.tableLayoutPanel1.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.tableLayoutPanel1.MinimumSize = new System.Drawing.Size(740, 530);
            this.tableLayoutPanel1.Name = "tableLayoutPanel1";
            this.tableLayoutPanel1.RowCount = 3;
            this.tableLayoutPanel1.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 5.979073F));
            this.tableLayoutPanel1.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 87.20588F));
            this.tableLayoutPanel1.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 6.91176462F));
            this.tableLayoutPanel1.Size = new System.Drawing.Size(1051, 1133);
            this.tableLayoutPanel1.TabIndex = 1;

            // 
            // tableLayoutPanel6
            // 
            this.tableLayoutPanel6.ColumnCount = 5;
            this.tableLayoutPanel1.SetColumnSpan(this.tableLayoutPanel6, 2);
            this.tableLayoutPanel6.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel6.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel6.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel6.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel6.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel6.Controls.Add(this.btnSave, 2, 0);
            this.tableLayoutPanel6.Controls.Add(this.btndelete, 3, 0);
            this.tableLayoutPanel6.Controls.Add(this.btn_close, 4, 0);
            this.tableLayoutPanel6.Dock = System.Windows.Forms.DockStyle.Fill;
            this.tableLayoutPanel6.Location = new System.Drawing.Point(4, 1057);
            this.tableLayoutPanel6.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.tableLayoutPanel6.Name = "tableLayoutPanel6";
            this.tableLayoutPanel6.RowCount = 1;
            this.tableLayoutPanel6.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 100F));
            this.tableLayoutPanel6.Size = new System.Drawing.Size(1043, 73);
            this.tableLayoutPanel6.TabIndex = 4;

            // 
            // btndelete
            // 
            this.btndelete.Dock = System.Windows.Forms.DockStyle.Fill;
            this.btndelete.FlatStyle = System.Windows.Forms.FlatStyle.Flat;
            this.btndelete.ForeColor = System.Drawing.Color.Maroon;
            this.btndelete.Location = new System.Drawing.Point(420, 3);
            this.btndelete.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.btndelete.Name = "btndelete";
            this.btndelete.Size = new System.Drawing.Size(200, 67);
            this.btndelete.TabIndex = 2;
            this.btndelete.Text = "Delete";
            this.btndelete.UseVisualStyleBackColor = true;
            this.btndelete.Click += new System.EventHandler(this.btndelete_Click);

            // 
            // btnSave
            // 
            this.btnSave.Dock = System.Windows.Forms.DockStyle.Fill;
            this.btnSave.FlatStyle = System.Windows.Forms.FlatStyle.Flat;
            this.btnSave.ForeColor = System.Drawing.Color.Maroon;
            this.btnSave.Location = new System.Drawing.Point(212, 3);
            this.btnSave.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.btnSave.Name = "btnSave";
            this.btnSave.Size = new System.Drawing.Size(200, 67);
            this.btnSave.TabIndex = 1;
            this.btnSave.Text = "Save";
            this.btnSave.UseVisualStyleBackColor = true;
            this.btnSave.Click += new System.EventHandler(this.btnSave_Click);

            // 
            // btn_close
            // 
            this.btn_close.FlatStyle = System.Windows.Forms.FlatStyle.Flat;
            this.btn_close.ForeColor = System.Drawing.Color.Maroon;
            this.btn_close.Location = new System.Drawing.Point(628, 3);
            this.btn_close.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.btn_close.Name = "btn_close";
            this.btn_close.Size = new System.Drawing.Size(200, 67);
            this.btn_close.TabIndex = 3;
            this.btn_close.Text = "Close";
            this.btn_close.UseVisualStyleBackColor = true;
            this.btn_close.Click += new System.EventHandler(this.btn_close_Click);

            // 
            // lblboardHeader
            // 
            this.lblboardHeader.AutoSize = true;
            this.tableLayoutPanel1.SetColumnSpan(this.lblboardHeader, 2);
            this.lblboardHeader.Dock = System.Windows.Forms.DockStyle.Fill;
            this.lblboardHeader.Font = new System.Drawing.Font("Segoe UI", 12F, System.Drawing.FontStyle.Bold);
            this.lblboardHeader.ForeColor = System.Drawing.Color.Maroon;
            this.lblboardHeader.Location = new System.Drawing.Point(4, 0);
            this.lblboardHeader.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.lblboardHeader.Name = "lblboardHeader";
            this.lblboardHeader.Size = new System.Drawing.Size(1043, 67);
            this.lblboardHeader.TabIndex = 0;
            this.lblboardHeader.Text = "Ticker Video Display";
            this.lblboardHeader.TextAlign = System.Drawing.ContentAlignment.MiddleCenter;

            // 
            // groupBox1
            // 
            this.groupBox1.BackColor = System.Drawing.Color.WhiteSmoke;
            this.groupBox1.Controls.Add(this.tableLayoutPanel4);
            this.groupBox1.Dock = System.Windows.Forms.DockStyle.Fill;
            this.groupBox1.Location = new System.Drawing.Point(529, 70);
            this.groupBox1.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.groupBox1.Name = "groupBox1";
            this.groupBox1.Padding = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.groupBox1.Size = new System.Drawing.Size(518, 981);
            this.groupBox1.TabIndex = 1;
            this.groupBox1.TabStop = false;
            this.groupBox1.Text = "Display Property";

            // 
            // tableLayoutPanel4 — 5 rows now (PTO, spacer, Soft Reset, Show Manual Messages, filler)
            // 
            this.tableLayoutPanel4.BackColor = System.Drawing.Color.Beige;
            this.tableLayoutPanel4.ColumnCount = 2;
            this.tableLayoutPanel4.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 50F));
            this.tableLayoutPanel4.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 50F));

            // Row 0 — PTO (in Sec)
            this.tableLayoutPanel4.Controls.Add(this.label15, 0, 0);
            this.tableLayoutPanel4.Controls.Add(this.cmbDelayTime, 1, 0);
            // Row 1 — Spacer (empty)
            // Row 2 — Soft Reset
            //this.tableLayoutPanel4.Controls.Add(this.lblSoftReset, 0, 2);
            //this.tableLayoutPanel4.Controls.Add(this.checkBoxSoftReset, 1, 2);
            // Row 3 — Show Manual Messages  [NEW]
            this.tableLayoutPanel4.Controls.Add(this.lblShowManualMessages, 0, 3);
            this.tableLayoutPanel4.Controls.Add(this.chkShowManualMessages, 1, 3);

            this.tableLayoutPanel4.Dock = System.Windows.Forms.DockStyle.Fill;
            this.tableLayoutPanel4.Location = new System.Drawing.Point(4, 31);
            this.tableLayoutPanel4.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.tableLayoutPanel4.Name = "tableLayoutPanel4";
            this.tableLayoutPanel4.RowCount = 5;
            this.tableLayoutPanel4.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 42F)); // PTO
            this.tableLayoutPanel4.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 30F)); // spacer
            this.tableLayoutPanel4.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 42F)); // Soft Reset
            this.tableLayoutPanel4.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Absolute, 42F)); // Show Manual Messages
            this.tableLayoutPanel4.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 100F)); // filler
            this.tableLayoutPanel4.Size = new System.Drawing.Size(510, 947);
            this.tableLayoutPanel4.TabIndex = 0;

            // 
            // cmbDelayTime
            // 
            this.cmbDelayTime.Dock = System.Windows.Forms.DockStyle.Fill;
            this.cmbDelayTime.FormattingEnabled = true;
            this.cmbDelayTime.Items.AddRange(new object[] { "5", "10", "20", "30", "40", "50", "60", "70", "80", "90", "100", "110", "120" });
            this.cmbDelayTime.Location = new System.Drawing.Point(259, 3);
            this.cmbDelayTime.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.cmbDelayTime.Name = "cmbDelayTime";
            this.cmbDelayTime.Size = new System.Drawing.Size(247, 36);
            this.cmbDelayTime.TabIndex = 23;

            // 
            // label15 — PTO (in Sec)
            // 
            this.label15.AutoSize = true;
            this.label15.Dock = System.Windows.Forms.DockStyle.Fill;
            this.label15.Location = new System.Drawing.Point(4, 0);
            this.label15.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.label15.Name = "label15";
            this.label15.Size = new System.Drawing.Size(247, 36);
            this.label15.TabIndex = 8;
            this.label15.Text = "PTO (in Sec)";
            this.label15.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // lblSoftReset
            //// 
            //this.lblSoftReset.AutoSize = true;
            //this.lblSoftReset.Dock = System.Windows.Forms.DockStyle.Fill;
            //this.lblSoftReset.Location = new System.Drawing.Point(4, 72);
            //this.lblSoftReset.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            //this.lblSoftReset.Name = "lblSoftReset";
            //this.lblSoftReset.Size = new System.Drawing.Size(247, 36);
            //this.lblSoftReset.TabIndex = 20;
            //this.lblSoftReset.Text = "Soft Reset";
            //this.lblSoftReset.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // checkBoxSoftReset
            // 
            //this.checkBoxSoftReset.Dock = System.Windows.Forms.DockStyle.Fill;
            //this.checkBoxSoftReset.CheckAlign = System.Drawing.ContentAlignment.MiddleLeft;
            //this.checkBoxSoftReset.Location = new System.Drawing.Point(259, 75);
            //this.checkBoxSoftReset.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            //this.checkBoxSoftReset.Name = "checkBoxSoftReset";
            //this.checkBoxSoftReset.Size = new System.Drawing.Size(247, 36);
            //this.checkBoxSoftReset.TabIndex = 28;
            //this.checkBoxSoftReset.UseVisualStyleBackColor = true;

            // 
            // lblShowManualMessages — [NEW]
            // 
            this.lblShowManualMessages.AutoSize = true;
            this.lblShowManualMessages.Dock = System.Windows.Forms.DockStyle.Fill;
            this.lblShowManualMessages.Location = new System.Drawing.Point(4, 114);
            this.lblShowManualMessages.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.lblShowManualMessages.Name = "lblShowManualMessages";
            this.lblShowManualMessages.Size = new System.Drawing.Size(247, 36);
            this.lblShowManualMessages.TabIndex = 29;
            this.lblShowManualMessages.Text = "Show Manual Messages";
            this.lblShowManualMessages.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // chkShowManualMessages — [NEW]
            // 
            this.chkShowManualMessages.Dock = System.Windows.Forms.DockStyle.Fill;
            this.chkShowManualMessages.CheckAlign = System.Drawing.ContentAlignment.MiddleLeft;
            this.chkShowManualMessages.Checked = true;
            this.chkShowManualMessages.CheckState = System.Windows.Forms.CheckState.Checked;
            this.chkShowManualMessages.Location = new System.Drawing.Point(259, 117);
            this.chkShowManualMessages.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.chkShowManualMessages.Name = "chkShowManualMessages";
            this.chkShowManualMessages.Size = new System.Drawing.Size(247, 36);
            this.chkShowManualMessages.TabIndex = 30;
            this.chkShowManualMessages.UseVisualStyleBackColor = true;

            // 
            // tableLayoutPanel2
            // 
            this.tableLayoutPanel2.ColumnCount = 1;
            this.tableLayoutPanel2.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 100F));
            this.tableLayoutPanel2.Controls.Add(this.groupBox2, 0, 0);
            this.tableLayoutPanel2.Controls.Add(this.groupBox3, 0, 1);
            this.tableLayoutPanel2.Dock = System.Windows.Forms.DockStyle.Fill;
            this.tableLayoutPanel2.Location = new System.Drawing.Point(4, 70);
            this.tableLayoutPanel2.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.tableLayoutPanel2.Name = "tableLayoutPanel2";
            this.tableLayoutPanel2.RowCount = 2;
            this.tableLayoutPanel2.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 65F));
            this.tableLayoutPanel2.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 35F));
            this.tableLayoutPanel2.Size = new System.Drawing.Size(517, 981);
            this.tableLayoutPanel2.TabIndex = 2;

            // 
            // groupBox2
            // 
            this.groupBox2.BackColor = System.Drawing.Color.WhiteSmoke;
            this.groupBox2.Controls.Add(this.tableLayoutPanel3);
            this.groupBox2.Dock = System.Windows.Forms.DockStyle.Fill;
            this.groupBox2.Location = new System.Drawing.Point(4, 3);
            this.groupBox2.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.groupBox2.Name = "groupBox2";
            this.groupBox2.Padding = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.groupBox2.Size = new System.Drawing.Size(509, 412);
            this.groupBox2.TabIndex = 0;
            this.groupBox2.TabStop = false;
            this.groupBox2.Text = "Display Address";

            // 
            // tableLayoutPanel3 — 5 rows
            // 
            this.tableLayoutPanel3.BackColor = System.Drawing.Color.Beige;
            this.tableLayoutPanel3.ColumnCount = 2;
            this.tableLayoutPanel3.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 48F));
            this.tableLayoutPanel3.ColumnStyles.Add(new System.Windows.Forms.ColumnStyle(System.Windows.Forms.SizeType.Percent, 52F));

            this.tableLayoutPanel3.Controls.Add(this.label6, 0, 0);
            this.tableLayoutPanel3.Controls.Add(this.txtIpConfig, 1, 0);
            this.tableLayoutPanel3.Controls.Add(this.label10, 0, 1);
            this.tableLayoutPanel3.Controls.Add(this.txtLocation, 1, 1);
            this.tableLayoutPanel3.Controls.Add(this.chkIsActive, 1, 2);
            this.tableLayoutPanel3.Controls.Add(this.lblNoOfLine, 0, 3);
            this.tableLayoutPanel3.Controls.Add(this.cmbNoOfLine, 1, 3);
            this.tableLayoutPanel3.Controls.Add(this.lblShowCoaches, 0, 4);
            this.tableLayoutPanel3.Controls.Add(this.chkShowCoaches, 1, 4);

            this.tableLayoutPanel3.Dock = System.Windows.Forms.DockStyle.Fill;
            this.tableLayoutPanel3.Location = new System.Drawing.Point(4, 31);
            this.tableLayoutPanel3.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.tableLayoutPanel3.Name = "tableLayoutPanel3";
            this.tableLayoutPanel3.RowCount = 5;
            this.tableLayoutPanel3.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel3.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel3.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel3.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel3.RowStyles.Add(new System.Windows.Forms.RowStyle(System.Windows.Forms.SizeType.Percent, 20F));
            this.tableLayoutPanel3.Size = new System.Drawing.Size(501, 378);
            this.tableLayoutPanel3.TabIndex = 0;

            // 
            // txtIpConfig
            // 
            this.txtIpConfig.Dock = System.Windows.Forms.DockStyle.Fill;
            this.txtIpConfig.Location = new System.Drawing.Point(244, 3);
            this.txtIpConfig.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.txtIpConfig.Name = "txtIpConfig";
            this.txtIpConfig.Size = new System.Drawing.Size(253, 35);
            this.txtIpConfig.TabIndex = 11;

            // 
            // txtLocation
            // 
            this.txtLocation.Dock = System.Windows.Forms.DockStyle.Fill;
            this.txtLocation.Location = new System.Drawing.Point(244, 78);
            this.txtLocation.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.txtLocation.Name = "txtLocation";
            this.txtLocation.Size = new System.Drawing.Size(253, 35);
            this.txtLocation.TabIndex = 13;
            this.txtLocation.Text = "NA";

            // 
            // label6
            // 
            this.label6.AutoSize = true;
            this.label6.Dock = System.Windows.Forms.DockStyle.Fill;
            this.label6.Location = new System.Drawing.Point(4, 0);
            this.label6.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.label6.Name = "label6";
            this.label6.Size = new System.Drawing.Size(232, 63);
            this.label6.TabIndex = 4;
            this.label6.Text = "IP Config";
            this.label6.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // label10
            // 
            this.label10.AutoSize = true;
            this.label10.Dock = System.Windows.Forms.DockStyle.Fill;
            this.label10.Location = new System.Drawing.Point(4, 63);
            this.label10.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.label10.Name = "label10";
            this.label10.Size = new System.Drawing.Size(232, 63);
            this.label10.TabIndex = 8;
            this.label10.Text = "Installed Location";
            this.label10.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // chkIsActive
            // 
            this.chkIsActive.AutoSize = true;
            this.chkIsActive.Checked = true;
            this.chkIsActive.CheckState = System.Windows.Forms.CheckState.Checked;
            this.chkIsActive.Dock = System.Windows.Forms.DockStyle.Fill;
            this.chkIsActive.Location = new System.Drawing.Point(244, 131);
            this.chkIsActive.Margin = new System.Windows.Forms.Padding(4, 5, 4, 5);
            this.chkIsActive.Name = "chkIsActive";
            this.chkIsActive.Size = new System.Drawing.Size(253, 53);
            this.chkIsActive.TabIndex = 14;
            this.chkIsActive.Text = "IsActive";
            this.chkIsActive.UseVisualStyleBackColor = true;

            // 
            // lblNoOfLine
            // 
            this.lblNoOfLine.AutoSize = true;
            this.lblNoOfLine.Dock = System.Windows.Forms.DockStyle.Fill;
            this.lblNoOfLine.Location = new System.Drawing.Point(4, 189);
            this.lblNoOfLine.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.lblNoOfLine.Name = "lblNoOfLine";
            this.lblNoOfLine.Size = new System.Drawing.Size(232, 63);
            this.lblNoOfLine.TabIndex = 15;
            this.lblNoOfLine.Text = "No. of Lines (4-8)";
            this.lblNoOfLine.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // cmbNoOfLine — default "4"
            // 
            this.cmbNoOfLine.Dock = System.Windows.Forms.DockStyle.Fill;
            this.cmbNoOfLine.DropDownStyle = System.Windows.Forms.ComboBoxStyle.DropDownList;
            this.cmbNoOfLine.FormattingEnabled = true;
            this.cmbNoOfLine.Items.AddRange(new object[] { "4", "5", "6", "7", "8" });
            this.cmbNoOfLine.Location = new System.Drawing.Point(244, 192);
            this.cmbNoOfLine.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.cmbNoOfLine.Name = "cmbNoOfLine";
            this.cmbNoOfLine.Size = new System.Drawing.Size(253, 36);
            this.cmbNoOfLine.TabIndex = 16;

            // 
            // lblShowCoaches
            // 
            this.lblShowCoaches.AutoSize = true;
            this.lblShowCoaches.Dock = System.Windows.Forms.DockStyle.Fill;
            this.lblShowCoaches.Location = new System.Drawing.Point(4, 315);
            this.lblShowCoaches.Margin = new System.Windows.Forms.Padding(4, 0, 4, 0);
            this.lblShowCoaches.Name = "lblShowCoaches";
            this.lblShowCoaches.Size = new System.Drawing.Size(232, 63);
            this.lblShowCoaches.TabIndex = 19;
            this.lblShowCoaches.Text = "Show Coaches";
            this.lblShowCoaches.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;

            // 
            // chkShowCoaches
            // 
            this.chkShowCoaches.AutoSize = true;
            this.chkShowCoaches.CheckAlign = System.Drawing.ContentAlignment.MiddleLeft;
            this.chkShowCoaches.Dock = System.Windows.Forms.DockStyle.Fill;
            this.chkShowCoaches.Location = new System.Drawing.Point(244, 318);
            this.chkShowCoaches.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.chkShowCoaches.Name = "chkShowCoaches";
            this.chkShowCoaches.Size = new System.Drawing.Size(253, 57);
            this.chkShowCoaches.TabIndex = 20;
            this.chkShowCoaches.UseVisualStyleBackColor = true;

            // 
            // groupBox3
            // 
            this.groupBox3.BackColor = System.Drawing.Color.WhiteSmoke;
            this.groupBox3.Controls.Add(this.flow_layout_language);
            this.groupBox3.Dock = System.Windows.Forms.DockStyle.Fill;
            this.groupBox3.Location = new System.Drawing.Point(4, 421);
            this.groupBox3.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.groupBox3.Name = "groupBox3";
            this.groupBox3.Padding = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.groupBox3.Size = new System.Drawing.Size(509, 177);
            this.groupBox3.TabIndex = 1;
            this.groupBox3.TabStop = false;
            this.groupBox3.Text = "Language Selection";

            // 
            // flow_layout_language
            // 
            this.flow_layout_language.BackColor = System.Drawing.Color.Beige;
            this.flow_layout_language.Dock = System.Windows.Forms.DockStyle.Fill;
            this.flow_layout_language.Location = new System.Drawing.Point(4, 31);
            this.flow_layout_language.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.flow_layout_language.Name = "flow_layout_language";
            this.flow_layout_language.Size = new System.Drawing.Size(501, 143);
            this.flow_layout_language.TabIndex = 0;

            // 
            // ucTVDBoardSetting
            // 
            this.AutoScaleDimensions = new System.Drawing.SizeF(10F, 25F);
            this.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font;
            this.AutoScroll = true;
            this.AutoScrollMinSize = new System.Drawing.Size(740, 530);
            this.Controls.Add(this.tableLayoutPanel1);
            this.Margin = new System.Windows.Forms.Padding(4, 3, 4, 3);
            this.Name = "ucTVDBoardSetting";
            this.Size = new System.Drawing.Size(1051, 1133);
            this.Load += new System.EventHandler(this.ucTVDBoardSetting_Load);
            this.tableLayoutPanel1.ResumeLayout(false);
            this.tableLayoutPanel1.PerformLayout();
            this.tableLayoutPanel6.ResumeLayout(false);
            this.groupBox1.ResumeLayout(false);
            this.tableLayoutPanel4.ResumeLayout(false);
            this.tableLayoutPanel4.PerformLayout();
            this.tableLayoutPanel2.ResumeLayout(false);
            this.groupBox2.ResumeLayout(false);
            this.tableLayoutPanel3.ResumeLayout(false);
            this.tableLayoutPanel3.PerformLayout();
            this.groupBox3.ResumeLayout(false);
            this.ResumeLayout(false);
        }

        #endregion

        // ---- Field declarations (ALL PRESENT) ----
        private System.Windows.Forms.TableLayoutPanel tableLayoutPanel1;
        private System.Windows.Forms.TableLayoutPanel tableLayoutPanel6;
        private System.Windows.Forms.Button btndelete;
        private System.Windows.Forms.Button btnSave;
        private System.Windows.Forms.Button btn_close;
        private System.Windows.Forms.Label lblboardHeader;
        private System.Windows.Forms.GroupBox groupBox1;
        private System.Windows.Forms.TableLayoutPanel tableLayoutPanel4;
        private System.Windows.Forms.ComboBox cmbDelayTime;
        private System.Windows.Forms.Label label15;
        //private System.Windows.Forms.Label lblSoftReset;
        //private System.Windows.Forms.CheckBox checkBoxSoftReset;

        // NEW – Show Manual Messages (Display Property)
        private System.Windows.Forms.Label lblShowManualMessages;
        private System.Windows.Forms.CheckBox chkShowManualMessages;

        private System.Windows.Forms.TableLayoutPanel tableLayoutPanel2;
        private System.Windows.Forms.GroupBox groupBox2;
        private System.Windows.Forms.TableLayoutPanel tableLayoutPanel3;
        private System.Windows.Forms.TextBox txtLocation;
        private System.Windows.Forms.TextBox txtIpConfig;
        private System.Windows.Forms.Label label10;
        private System.Windows.Forms.Label label6;
        private System.Windows.Forms.CheckBox chkIsActive;

        // No. of Lines (4..8)
        private System.Windows.Forms.Label lblNoOfLine;
        private System.Windows.Forms.ComboBox cmbNoOfLine;

        // Show Coaches
        private System.Windows.Forms.Label lblShowCoaches;
        private System.Windows.Forms.CheckBox chkShowCoaches;

        private System.Windows.Forms.GroupBox groupBox3;
        private System.Windows.Forms.FlowLayoutPanel flow_layout_language;
    }
}