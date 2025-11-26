`include "define.sv"
import mem_pkg::*;

module tb;

    // 时钟和复位信号
    logic clk;
    logic RSTNa, RSTNb;
    
    // 通道A信号
    mode_e WRDSLa;
    logic CSa, WRa;
    ram_wide_t DINa;
    ram_deep_t ADDRa;
    ram_wide_t DOUTa;
    
    // 通道B信号
    logic CSb, WRb;
    ram_wide_t DINb;
    ram_deep_t ADDRb;
    ram_wide_t DOUTb;
    
    // 测试控制信号
    logic [7:0] test_pass;
    logic [7:0] test_fail;
    integer error_count;
    
    // 时钟生成 - 100MHz
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end
    
    // 测试数据
    ram_wide_t test_data_a, test_data_b;
    ram_wide_t expected_data_a, expected_data_b;
    
    // DUT实例化
    ram32gp #(.RAM_WIDTH(256), .RAM_DEEPTH(32)) dut (
        .clk(clk),
        .WRDSLa(WRDSLa),
        .RSTNa(RSTNa),
        .CSa(CSa),
        .WRa(WRa),
        .DINa(DINa),
        .ADDRa(ADDRa),
        .DOUTa(DOUTa),
        .RSTNb(RSTNb),
        .CSb(CSb),
        .WRb(WRb),
        .DINb(DINb),
        .ADDRb(ADDRb),
        .DOUTb(DOUTb)
    );
    
    // 测试任务 - 单端口写
    task single_port_write(
        input logic [31:0] addr,
        input ram_wide_t data,
        input mode_e mode
    );
        begin
            @(posedge clk);
            WRDSLa <= mode;
            CSa <= 1'b1;
            WRa <= 1'b1;
            ADDRa <= addr;
            DINa <= data;
            
            @(posedge clk);
            CSa <= 1'b0;
            WRa <= 1'b0;
        end
    endtask
    
    // 测试任务 - 单端口读
    task single_port_read(
        input logic [31:0] addr,
        input mode_e mode,
        output ram_wide_t data
    );
        begin
            @(posedge clk);
            WRDSLa <= mode;
            CSa <= 1'b1;
            WRa <= 1'b0;
            ADDRa <= addr;
            
            @(posedge clk);
            data = DOUTa;
            CSa <= 1'b0;
        end
    endtask
    
    // 测试任务 - 双端口同时写
    task dual_port_write(
        input logic [31:0] addr_a,
        input ram_wide_t data_a,
        input logic [31:0] addr_b,
        input ram_wide_t data_b,
        input mode_e mode
    );
        begin
            @(posedge clk);
            WRDSLa <= mode;
            CSa <= 1'b1;
            WRa <= 1'b1;
            ADDRa <= addr_a;
            DINa <= data_a;
            
            CSb <= 1'b1;
            WRb <= 1'b1;
            ADDRb <= addr_b;
            DINb <= data_b;
            
            @(posedge clk);
            CSa <= 1'b0;
            WRa <= 1'b0;
            CSb <= 1'b0;
            WRb <= 1'b0;
        end
    endtask
    
    // 测试任务 - 双端口同时读
    task dual_port_read(
        input logic [31:0] addr_a,
        input logic [31:0] addr_b,
        input mode_e mode,
        output ram_wide_t data_a,
        output ram_wide_t data_b
    );
        begin
            @(posedge clk);
            WRDSLa <= mode;
            CSa <= 1'b1;
            WRa <= 1'b0;
            ADDRa <= addr_a;
            
            CSb <= 1'b1;
            WRb <= 1'b0;
            ADDRb <= addr_b;
            
            @(posedge clk);
            data_a = DOUTa;
            data_b = DOUTb;
            
            CSa <= 1'b0;
            CSb <= 1'b0;
        end
    endtask
    
    // 测试数据生成函数
    function ram_wide_t generate_test_data(input integer seed);
        ram_wide_t data;
        integer i;
        begin
            for (i = 0; i < 4; i = i + 1) begin
                data[i*64 +: 64] = {8'hAA, 8'hBB, 8'hCC, 8'hDD, 8'hEE, 8'hFF, 8'h00, 8'h11} ^ 
                                  {8'h00, 8'h11, 8'h22, 8'h33, 8'h44, 8'h55, 8'h66, 8'h77} ^ seed;
            end
            return data;
        end
    endfunction
    
    logic all_passed;
    
    initial begin
        $vcdpluson();
        $vcdplusfile("tb.vpd");
        
        // 可选：添加特定信号的关注
        $vcdplusmemon();  // 开启内存数组dump
        $vcdplusautoflushon();  // 自动刷新，防止数据丢失
    end

    
    // 主测试流程
    initial begin
        $display("=== Testbench Started at time %0t ===", $time);
        
        // 初始化
        error_count = 0;
        test_pass = 8'h00;
        test_fail = 8'h00;
        
        // 复位初始化
        RSTNa = 1'b0;
        RSTNb = 1'b0;
        CSa = 1'b0;
        WRa = 1'b0;
        CSb = 1'b0;
        WRb = 1'b0;
        ADDRa = 32'h0;
        ADDRb = 32'h0;
        DINa = 256'h0;
        DINb = 256'h0;
        WRDSLa = B32;
        
        // 等待两个时钟周期让信号稳定
        repeat(2) @(posedge clk);
        $display("=== Reset sequence started ===");
        
        // 释放复位
        RSTNa = 1'b1;
        RSTNb = 1'b1;
        
        repeat(2) @(posedge clk);
        $display("=== Reset completed, starting tests ===");
        
        // 测试1: B32模式基本读写测试
        $display("=== Test 1: B32 Mode Basic Read/Write ===");
        test_data_a = generate_test_data(32'h12345678);
        single_port_write(32'h00000000, test_data_a, B32);
        single_port_read(32'h00000000, B32, expected_data_a);
        
        if (expected_data_a == test_data_a) begin
            $display("B32 Write/Read Test PASSED");
            test_pass[0] = 1'b1;
        end else begin
            $display("B32 Write/Read Test FAILED: Expected %h, Got %h", test_data_a, expected_data_a);
            test_fail[0] = 1'b1;
            error_count = error_count + 1;
        end
        
        // 测试2: B64模式基本读写测试
        $display("=== Test 2: B64 Mode Basic Read/Write ===");
        test_data_a = generate_test_data(32'h87654321);
        single_port_write(32'h00000000, test_data_a, B64);
        single_port_read(32'h00000000, B64, expected_data_a);
        
        if (expected_data_a == test_data_a) begin
            $display("B64 Write/Read Test PASSED");
            test_pass[1] = 1'b1;
        end else begin
            $display("B64 Write/Read Test FAILED: Expected %h, Got %h", test_data_a, expected_data_a);
            test_fail[1] = 1'b1;
            error_count = error_count + 1;
        end
        
        // 测试3: 不同地址写入测试
        $display("=== Test 3: Different Address Write Test ===");
        for (integer i = 0; i < 8; i = i + 1) begin
            test_data_a = generate_test_data(i);
            single_port_write(i * 32'h00000004, test_data_a, B32);
        end
        
        // 读取验证
        all_passed = 1'b1;
        for (integer i = 0; i < 8; i = i + 1) begin
            single_port_read(i * 32'h00000004, B32, expected_data_a);
            test_data_a = generate_test_data(i);
            if (expected_data_a !== test_data_a) begin
                $display("Address %h Test FAILED: Expected %h, Got %h", i*32'h00000004, test_data_a, expected_data_a);
                all_passed = 1'b0;
                error_count = error_count + 1;
            end
        end
        
        if (all_passed) begin
            $display("Different Address Test PASSED");
            test_pass[2] = 1'b1;
        end else begin
            test_fail[2] = 1'b1;
        end
        
        // 测试4: 双端口同时访问不同地址
        $display("=== Test 4: Dual Port Access Different Addresses ===");
        test_data_a = generate_test_data(32'hAAAA5555);
        test_data_b = generate_test_data(32'h5555AAAA);
        
        dual_port_write(32'h00000008, test_data_a, 32'h0000000C, test_data_b, B32);
        dual_port_read(32'h00000008, 32'h0000000C, B32, expected_data_a, expected_data_b);
        
        if ((expected_data_a == test_data_a) && (expected_data_b == test_data_b)) begin
            $display("Dual Port Different Address Test PASSED");
            test_pass[3] = 1'b1;
        end else begin
            $display("Dual Port Different Address Test FAILED");
            $display("Port A: Expected %h, Got %h", test_data_a, expected_data_a);
            $display("Port B: Expected %h, Got %h", test_data_b, expected_data_b);
            test_fail[3] = 1'b1;
            error_count = error_count + 1;
        end
        
        // 测试5: 双端口同时访问相同地址（冲突测试）
        $display("=== Test 5: Dual Port Access Same Address (Conflict Test) ===");
        test_data_a = generate_test_data(32'h11111111);
        test_data_b = generate_test_data(32'h22222222);
        
        dual_port_write(32'h00000010, test_data_a, 32'h00000010, test_data_b, B32);
        
        // 等待一个时钟周期让冲突处理完成
        repeat(1) @(posedge clk);
        
        single_port_read(32'h00000010, B32, expected_data_a);
        
        // 由于端口B优先级高，应该读到端口B的数据
        if (expected_data_a == test_data_b) begin
            $display("Conflict Resolution Test PASSED (Port B priority)");
            test_pass[4] = 1'b1;
        end else begin
            $display("Conflict Resolution Test FAILED: Expected %h, Got %h", test_data_b, expected_data_a);
            test_fail[4] = 1'b1;
            error_count = error_count + 1;
        end

        ////////
        //

        test_data_a = generate_test_data(32'h12345654);
        single_port_write(32'd5, test_data_a, B32);
        single_port_read(32'd5, B32, expected_data_a);
        
        test_data_a = generate_test_data(32'h87111121);
        single_port_write(32'd42, test_data_a, B32);
        single_port_read(32'd42, B32, expected_data_a);

        test_data_a = generate_test_data(32'h22221121);
        single_port_write(32'd73, test_data_a, B64);
        single_port_read(32'd73, B64, expected_data_a);

        ////////
        // 测试总结
        //
        repeat(5) @(posedge clk);
        
        $display("\n=== Test Summary ===");
        $display("Total Tests: 5");
        $display("Passed: %d", $countones(test_pass));
        $display("Failed: %d", $countones(test_fail));
        $display("Total Errors: %d", error_count);
        
        if (error_count == 0) begin
            $display("ALL TESTS PASSED!");
        end else begin
            $display("SOME TESTS FAILED!");
        end
        
        // 等待一段时间确保所有信号稳定
        repeat(10) @(posedge clk);
        
        $display("=== Simulation completed successfully ===");
        #100;
        $finish;
    end
    
    // 超时保护
    initial begin
        #10000; // 10us超时
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule